Diagnostics, pooling and plotting for AGCM
====================

Running diagnostics
--------------------

Use the `make_diag_job` extracted by `setup-canesm`, to construct a diagnostic string 
(with built in xfer job), and submit this to the relevant ppp.

The default diagnostics includes the following diagnostic decks:

    delmodinfo.dk
    gpintstat2.dk
    gsstats7.dk
    xstats5.dk
    xtrachem.dk
    xtraconv2.dk
    effrdsrbc1.dk
    aodpth_volc1.dk
    cleanall.dk

They are all merged into a single diagnostic deck `merged_diag_deck.dk` to run it more efficiently
as a single submission job per month and it is available for use in

     CanESM5/CanDIAG/diag4/

If you wish to modify the default diagnostic string, you will need to do an
additional step before submitting the diagnostic job string as outlined below.

Modifying diagnostics
---------------------

To modify the diagnostics or to create new diagnostics, first make the changes in the CanDIAG source code
(following the instructions in [Developing_readme.md](Developing_readme.md) for changes to be contributed back).
Once the existing decks are modified, or new decks are created in `CanESM5/CanDIAG/diag4/`,
you must first create a merged diagnostics deck for your run on the XC40. Do this by creating the `merge_diag_decks`
script, if it does not already exist, with these lines:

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
 
Modify the `input_decks` line to include new decks (or to remove the existing ones). Execute the script to create 
the merged deck:

    merge_diag_decks

NB: You must create this merge deck on the XC40, and you must have sourced the run environment (`. env-setup-file`).

At this point, you can submit your job, and these new diagnostics should be done.

If you are sure that your merged deck is to be used by others, you might move your merged deck to be the default, with:

    mv $RUNID_ROOT/CanESM/CCCma_tools/bin_xc_linux64/merged_diag_deck.dk $RUNID_ROOT/CanESM/CanDIAG/diag4

and of course add and commit this change to CanDIAG on your own branch.
