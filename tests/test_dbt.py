"""dbt test wrapper — runs dbt test and asserts exit code."""

import os
import shutil
import subprocess
import sysconfig
from pathlib import Path

import pytest
from dotenv import dotenv_values

DBT_PROJECT_DIR = Path(__file__).resolve().parent.parent / "dbt_project"


@pytest.mark.skipif(
    not (DBT_PROJECT_DIR / "dbt_project.yml").exists(), reason="dbt project not found"
)
class TestDbt:
    def _run_dbt(self, *args):
        dbt = shutil.which("dbt", path=sysconfig.get_path("scripts")) or shutil.which("dbt")
        assert dbt, "Install dbt-postgres and run dbt deps in dbt_project first"
        cmd = [
            dbt,
            *args,
            "--project-dir",
            str(DBT_PROJECT_DIR),
            "--profiles-dir",
            str(DBT_PROJECT_DIR),
        ]
        settings = dotenv_values(DBT_PROJECT_DIR.parent / ".env")
        env = {k: v for k, v in settings.items() if k.startswith("POSTGRES_") and v is not None}
        result = subprocess.run(
            cmd, capture_output=True, text=True, cwd=DBT_PROJECT_DIR, env={**env, **os.environ}
        )
        return result

    def test_dbt_debug(self):
        result = self._run_dbt("debug")
        assert result.returncode == 0, f"dbt debug failed:\n{result.stdout}\n{result.stderr}"

    def test_dbt_compile(self):
        result = self._run_dbt("compile")
        assert result.returncode == 0, f"dbt compile failed:\n{result.stdout}\n{result.stderr}"

    def test_dbt_test(self):
        result = self._run_dbt("test")
        assert result.returncode == 0, f"dbt test failed:\n{result.stdout}\n{result.stderr}"
