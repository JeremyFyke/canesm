Diagnostics for AGCM
====================

Turning on default diagnostics
------------------------------

Diagnostics are not setup by default, but can be run. `setup-canesm` will extract a diagnostics
basefile (`basefile_diag`) automatically (into the PWD). To turn diagnostics on the user must 
change the `JOBDESC` variable in the make_job to include the diagnostics line 
(as indicated in the comments):

    basefile_diag:m

The full `JOBDESC` line with diagnostics would look like:

    JOBDESC="basefile_pah-017:m basefile_diag:m basefile_rtd:12m"

As can be seen at the bottom of the `basefile_diag`, the deck to be used is called 
`merged_diag_deck.dk`. That is, the merged deck technology is being used. A default
version of this exits in 

    CanESM5/CanDIAG/diag4/


NB: Diagnostics are not setup by default because as of yet they cannot be run efficiently. In
the current system, the diagnostics will be run in serial with the model, using a full compute
node on the XC40. This slows the model and wastes resources, and is ear-marked for improvement.

Modifying diagnostics
---------------------

To modify the diagnostics or to create new diagnostics, first make the changes to the appropriate decks in the CanDIAG source
code (following the instructions in [Developing_readme.md](Developing_readme.md) for changes to be
contributed back). Before you can run your new diagnostics however, you must first create a merged
diagnostics deck for your run on the XC40. Do this using the `merge_diag_decks` script, following this example:

    # Define input and output decks
    input_decks="delmodinfo.dk gpintstat2.dk gsstats7.dk xstats5.dk xtrachem.dk xtraconv2.dk effrdsrbc1.dk aodpth_volc1.dk cleanall.dk"
    output_deck="$RUNID_ROOT/CanESM/CCCma_tools/bin_xc_linux64/merged_diag_deck.dk"
    diag_libs="$CCRNSRC/source/diag4"

    # create the merged deck
    merge_diag_decks -f -o ${output_deck} -l ${diag_libs} ${input_decks}  


here

  - `input_decks` is a list of input decks to be used/merged. Change as needed. You might have added new decks.
  - `output_deck` is the merged output deck. (It must be accessible. The default above should be used).
  - `diag_libs` are the source deck location (which may have been modified). This path should not need to be changed.
  

NB: You must create this merge deck on the XC40, and you must have sourced the run environment (`. env-setup-file`).

At this point, you can submit your job, and these new diagnostics should be done.

If you are sure that your merged deck is to be used by others, you might move your merged deck to be the default, with:

    mv $RUNID_ROOT/CanESM/CCCma_tools/bin_xc_linux64/merged_diag_deck.dk $RUNID_ROOT/CanESM/CanDIAG/diag4

and of course add and commit this change to CanDIAG on your own branch.

