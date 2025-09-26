import re
import sys
from canproc.cli import process_pipeline
from canproc.dag.utils import register_module
from canproc import diagnostics
if __name__ == '__main__':
    register_module(diagnostics, prefix="candiag")
    sys.argv[0] = re.sub(r'(-script\.pyw|\.exe)?$', '', sys.argv[0])
    sys.exit(process_pipeline())
