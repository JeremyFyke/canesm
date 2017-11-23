Diagnostics, pooling and plotting for AGCM
====================

Running diagnostics
------------------------------

Diagnostics are not setup by default, but can be run on xc40 after the model run is finished.
The script `setup-canesm` will extract a diagnostic basefile (`basefile_diag`) and model make job file
(`make_job_$runid`) automatically into the local directory. Make a copy of `make_job_$runid`

    cp make_job_$runid make_diag_job_$runid

Edit `make_diag_job_$runid` to make the following 3 changes:

    ...
    months=1
    ...
    JOBDESC="basefile_diag:m"
    ...
    fout="${runid}_${range}_diag_job"
    ...
    
You may also need to adjust `start` and `stop` values for the first and last year.
Create the diagnostics job string by executing the modified make job file:

    make_diag_job_$runid

The diagnostics job string will be saved in `${runid}_${range}_diag_job`.

If you wish to use the default diagnostics, you are now ready to submit the job

    rsub brooks ${runid}_${range}_diag_job

(or `hare` instead of `brooks`). This job will create standard diagnostic files `*_gp` and `*_xp` in $RUNPATH/.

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


NB2: Diagnostics are not setup by default because as of yet they cannot be run efficiently. In
the current system, the diagnostics will be run using a full compute node on the XC40.
This wastes resources, and is ear-marked for improvement.

Pooling and plotting
------------------------------

Once diagnostics job is finished, you can do pooling and plotting. 

    cp /home/ccc104/PRODUCTION/rsk001/rsk001_pooling_job ${runid}_pooling_job
    cp /home/ccc104/PRODUCTION/rsk001/rsk001_pooled_plot_job ${runid}_pooled_plot_job
    
Edit the files to modify `runid` with global substitution. The above job strings are set up for
the standard 2003-2008 period. Submit the pooling job first, and once it is finished, submit the second
job to produce the usual plotmix/anomaly plots. The plots should appear in user's ~/plots directory
on a server machine in Victoria.