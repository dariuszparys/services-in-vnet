"""Run the repository's resource and variable compliance scenarios on a mock plan."""

import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile


TERRAFORM = Path(__file__).resolve().parents[1] / "terraform"
ROOT_MODULE = TERRAFORM / "Provision-VNet-Infrastructure"


def check_plan(enable_vnet):
    result = subprocess.run(
        [
            "terraform", "test", "-test-directory=mock-tests",
            "-filter=mock-tests/deployment.tftest.hcl",
            "-verbose", "-json", f"-var=enable_vnet={enable_vnet}",
        ],
        cwd=ROOT_MODULE,
        stdout=subprocess.PIPE,
        text=True,
    )
    events = [json.loads(line) for line in result.stdout.splitlines()]
    for event in events:
        if event["type"] == "diagnostic":
            diagnostic = event["diagnostic"]
            print(diagnostic["summary"], diagnostic["detail"], sep="\n", file=sys.stderr)
        elif event["type"] == "test_summary":
            print(event["@message"], flush=True)
    result.check_returncode()

    plans = [event["test_plan"] for event in events if event["type"] == "test_plan"]
    if len(plans) != 1 or not plans[0].get("resource_changes"):
        raise ValueError("Expected one Terraform test plan with resource changes")
    plan = plans[0]

    # Terraform test emits resource_changes, but omits the configuration graph.
    # Our Gherkin steps inspect planned resource values and the enable_vnet input.
    # terraform-compliance also requires these two sections to read a plan.
    compliance_input = {
        "format_version": plan["plan_format_version"],
        "terraform_version": next(e["terraform"] for e in events if e["type"] == "version"),
        "resource_changes": plan["resource_changes"],
        "variables": {"enable_vnet": {"value": enable_vnet == "true"}},
        "planned_values": {"root_module": {}},
        "configuration": {"root_module": {}},
    }
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "mock-plan.json"
        path.write_text(json.dumps(compliance_input), encoding="utf-8")
        subprocess.run(
            ["terraform-compliance", "-p", str(path), "-f", str(TERRAFORM / "features")],
            cwd=directory,
            check=True,
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("enable_vnet", choices=["false", "true"])
    check_plan(parser.parse_args().enable_vnet)
