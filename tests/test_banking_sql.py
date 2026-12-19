from pathlib import Path
import re
import unittest

import sqlglot


ROOT = Path(__file__).parents[1]
SCRIPT = ROOT / "banca_online.sql"
SOURCE = SCRIPT.read_text(encoding="utf-8-sig")
SOURCE_LOWER = SOURCE.lower()


class BankingSqlTests(unittest.TestCase):
    def test_schema_data_and_queries_parse_in_mysql_dialect(self):
        parseable_sql = re.sub(r"DELIMITER\s+\$\$.*?DELIMITER\s*;", "", SOURCE, flags=re.I | re.S)
        parseable_sql = re.sub(r"\bCALL\s+\w+\s*\([^;]*\);", "", parseable_sql, flags=re.I)
        statements = sqlglot.parse(parseable_sql, read="mysql", error_level="RAISE")
        self.assertGreater(len(statements), 80)
        self.assertTrue(all(statement is not None for statement in statements))

    def test_routines_are_declared_once(self):
        for name in (
            "Realizar_Deposito",
            "Realizar_Retiro",
            "Calcular_Interes_Prestamo",
            "Crear_Prestamo",
            "Crear_Pago",
            "Verificar_Saldo_Activo",
            "Actualizar_Estado_Cuenta",
        ):
            with self.subTest(routine=name):
                self.assertEqual(len(re.findall(rf"create\s+(?:procedure|function)\s+{name}\b", SOURCE, re.I)), 1)

    def test_script_only_resets_its_dedicated_demo_database(self):
        self.assertIn("drop database if exists online_banking_demo", SOURCE_LOWER)
        self.assertEqual(len(re.findall(r"drop\s+database", SOURCE_LOWER)), 1)
        self.assertIn("synthetic demonstration data only", SOURCE_LOWER)

    def test_seeded_foreign_keys_reference_existing_account_ids(self):
        self.assertIn("(1, '6060606060', 'ahorros'", SOURCE_LOWER)
        self.assertIn("(1, 6, 'testc-00000006'", SOURCE_LOWER)
        self.assertNotIn("foreign_key_checks", SOURCE_LOWER)
        self.assertNotIn("set global", SOURCE_LOWER)

    def test_routine_calls_use_concrete_demo_arguments(self):
        calls = re.findall(r"call\s+(\w+)\s*\(([^)]*)\)", SOURCE_LOWER)
        self.assertEqual(
            [name for name, _ in calls],
            ["realizar_deposito", "realizar_retiro", "crear_prestamo", "crear_pago", "actualizar_estado_cuenta"],
        )
        self.assertTrue(all("p_" not in args for _, args in calls))
        self.assertIn("where cuenta_id = p_cuenta_id", SOURCE_LOWER)
        self.assertNotRegex(SOURCE_LOWER, r"\b(\w+_id)\s*=\s*\1\b")

    def test_balance_changing_routines_validate_inputs_and_roll_back_failures(self):
        self.assertGreaterEqual(SOURCE_LOWER.count("p_monto is null or p_monto <= 0"), 3)
        self.assertGreaterEqual(SOURCE_LOWER.count("rollback;"), 3)
        self.assertGreaterEqual(SOURCE_LOWER.count("commit;"), 3)
        self.assertIn("insert into transacciones (cuenta_id, usuario_id, tipo_transaccion", SOURCE_LOWER)


if __name__ == "__main__":
    unittest.main()
