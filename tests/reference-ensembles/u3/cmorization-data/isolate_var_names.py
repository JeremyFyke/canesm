# reprocess successful output lists to isolate the variable name:
# {short_name}_{branding}_{frequency}_{region}
# everything else is not needed

from pathlib import Path

# operate on all lists present in successful_output_lists
# this is so quick that it doesn't hurt to do all at once or to reprocess any
var_lists = [vlist for vlist in Path("successful_output_lists").rglob("*") if vlist.is_file()]

for vlist in var_lists:
    with open(vlist, "r") as file:
        vlist_lines = file.readlines()

    vlist_short = []  # this will be the resulting list that we write out
    for var in vlist_lines:
        # we need just the first four segments of the file name: short var name, branding, frequency, and region
        # remove the path, break up the file on underscores, and rejoin the first four items 
        if '/' in var: 
            # the path is included in the name, remove that and the rest of the file name
            var_tmp = '_'.join(var.split('/')[-1].split('_')[0:4]) + '\n'
        else:
            # possibly redundant, but remove any potential additional info (e.g., if it is a full file name)
            var_tmp = '_'.join(var.split('_')[0:4])
        vlist_short.append(var_tmp)

    # write all lines to the file
    with open(vlist, "w") as file:
        for var in vlist_short:
            file.write(var)