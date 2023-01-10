import yaml
import glob

# This will search for any string in the yaml based upon the key.
# E.g.
# key = 'biome' (must match those in the yamls; case insensitive)
# searchString = 'DBF' (case insensitive)
# Returns a list of sites that match the searchString for that key.

# JM Jan 2023

cbcpath='/home/rjm001/CLASSIC/inputFiles/FLUXNETsites/'
key = 'biome'
searchString = 'DBF'

for name in glob.glob(cbcpath + '*'):
    #print (name)
    site=name.rsplit('/', 1)[1]
    #print (site)

    # Now check each site for the info we want from the yaml
    yamlfile = cbcpath + site + "/siteinfo.yaml"
    #try:
    with open(yamlfile, "r") as f:
        contents = yaml.safe_load(f)
    #print ("site in CBC", site)

    if (contents[key].lower() == searchString.lower()):

        print ("site is ",searchString,": ", site)
