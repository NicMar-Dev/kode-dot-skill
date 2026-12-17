"""Validate the skill and check published releases and documentation."""
from diagnostics import parser, report, run

cli = parser(__doc__)
cli.add_argument("--offline", action="store_true", help="Run local validation only")
args = cli.parse_args()
local, details = run(["bash", "scripts/validate.sh"], 180)
remote, upstream = (0, "skipped") if args.offline else run(["bash", "scripts/check-upstream.sh"], 1500)
code = max(local, remote)
report(args, code if code in (0, 1) else 2, validation=details, upstream=upstream)
