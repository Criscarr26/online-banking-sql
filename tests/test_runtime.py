"""Runs banca_online.sql on a real MySQL server and checks what each routine does.

Opt-in, because the script recreates the database online_banking_demo. Point it to a disposable server:

    set MYSQL_TEST_ARGS=-h127.0.0.1 -P3306 -uroot
    python -m unittest tests.test_runtime -v

MYSQL_CLIENT holds the path of the client when mysql is not in PATH.
"""
import os
import shlex
import subprocess
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "banca_online.sql"
ARGS = os.environ.get("MYSQL_TEST_ARGS")
CLIENT = os.environ.get("MYSQL_CLIENT", "mysql")


def run(sql, database=()):
    return subprocess.run(
        [CLIENT, "--no-defaults", *shlex.split(ARGS), "--default-character-set=utf8mb4", "-N", "-B", *database],
        input=sql.encode("utf-8"), capture_output=True, timeout=120,
    )


@unittest.skipUnless(ARGS, "set MYSQL_TEST_ARGS to run against a disposable MySQL server")
class RuntimeTests(unittest.TestCase):
    def setUp(self):
        result = run(SCRIPT.read_text(encoding="utf-8-sig"))
        self.assertEqual(result.returncode, 0, result.stderr.decode("utf-8", "replace"))

    def query(self, sql):
        result = run(sql, ["online_banking_demo"])
        self.assertEqual(result.returncode, 0, result.stderr.decode("utf-8", "replace"))
        return result.stdout.decode("utf-8").split()

    def state(self, account=1):
        return self.query(
            f"SELECT Saldo FROM Cuentas WHERE Cuenta_ID = {account};"
            "SELECT COUNT(*) FROM Transacciones; SELECT COUNT(*) FROM Pagos; SELECT COUNT(*) FROM Prestamos;"
        )

    def assertRejected(self, call, message):
        before = self.state()
        result = run(call, ["online_banking_demo"])
        self.assertNotEqual(result.returncode, 0, call)
        self.assertIn(message, result.stderr.decode("utf-8", "replace"))
        self.assertEqual(self.state(), before, f"{call} changed the data")

    def test_valid_operations_change_balance_and_ledger(self):
        balance, movements, payments, _ = self.state()
        self.assertEqual(balance, "5025.00")
        self.query("CALL Realizar_Deposito(1, 100); CALL Realizar_Retiro(1, 40); CALL Crear_Pago(1, 1, 10);")
        self.assertEqual(self.state()[:3], ["5075.00", str(int(movements) + 3), str(int(payments) + 1)])

    def test_invalid_operations_leave_the_data_unchanged(self):
        for call, message in [
            ("CALL Realizar_Deposito(1, 0)", "Deposit amount must be positive"),
            ("CALL Realizar_Deposito(1, NULL)", "Deposit amount must be positive"),
            ("CALL Realizar_Deposito(999, 10)", "Active account was not found"),
            ("CALL Realizar_Deposito(4, 10)", "Active account was not found"),
            ("CALL Realizar_Retiro(1, -5)", "Withdrawal amount must be positive"),
            ("CALL Realizar_Retiro(1, 5025.01)", "insufficient funds"),
            ("CALL Crear_Pago(2, 1, 10)", "Active account was not found"),
            ("CALL Crear_Pago(1, 1, 999999)", "insufficient funds"),
            ("CALL Crear_Prestamo(1, 1, 1000, 5, '2025-01-01', '2024-01-01')", "Loan amount, rate, or dates are invalid"),
            ("CALL Crear_Prestamo(2, 1, 1000, 5, '2024-01-01', '2025-01-01')", "Account must be active and owned by the user"),
            ("CALL Actualizar_Estado_Cuenta(1, 'Perdida')", "Unsupported account status"),
        ]:
            with self.subTest(call=call):
                self.assertRejected(call, message)

    def test_a_blocked_account_rejects_withdrawals(self):
        self.query("CALL Actualizar_Estado_Cuenta(1, 'Bloqueada')")
        self.assertRejected("CALL Realizar_Retiro(1, 10)", "Active account was not found")
        self.assertEqual(self.query("SELECT Verificar_Saldo_Activo(1)"), ["0"])

    def test_loan_interest_is_simple_interest_by_elapsed_days(self):
        stored, expected, missing = self.query(
            "SELECT Calcular_Interes_Prestamo(1);"
            "SELECT ROUND(Monto_Prestamo * Tasa_Interes / 100 * GREATEST(DATEDIFF(CURDATE(), Fecha_Emision), 0) / 365, 2)"
            " FROM Prestamos WHERE Prestamo_ID = 1; SELECT Calcular_Interes_Prestamo(999);"
        )
        self.assertAlmostEqual(float(stored), float(expected), delta=0.5)
        self.assertEqual(missing, "NULL")


if __name__ == "__main__":
    unittest.main()
