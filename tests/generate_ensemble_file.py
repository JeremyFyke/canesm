import yaml
import os
import sys

input_file = sys.argv[1]
output_file = sys.argv[2]
ver = sys.argv[3]

# input_file = 'default_test.yaml'
# output_file = 'default_test_ver.yaml'
# ver = 'ensemble-integration'

options = yaml.load(open(input_file), Loader=yaml.SafeLoader)
options['ver'] = ver

yaml.dump(options, open(output_file, 'w'))
