Creating Your Forks
-------------------
As part of a forking workflow, the first thing you need to do is create your forks! 
To do so, follow the steps below:

1. Navigate to the `CanESM Repository <https://gitlab.science.gc.ca/CanESM/CanESM5>`_ 
   and fork the repository into your namespace by clicking the "Fork" button on the project dashboard

   .. image:: /images/ForkButton.png
        :align: center
        :alt: Fork Button

   which will bring you to a **Fork Project** menu. From here, select your own personal namespace, i.e. 

   .. image:: /images/NameSpaceButton.png
        :align: center
        :width: 150
        :alt: Name Space Buttong

   At this stage, you should then be on your own personal version of the CanESM
   super repository. In the top left you should see something similar to,   

   .. image:: /images/NameSpaceEx1.png
        :align: center
        :width: 200
        :alt: Name Space Example

   with your name instead. Additionally, in the ``ssh`` address section you should see:

   .. code-block:: shell

        git@gitlab.science.gc.ca:user123/CanESM5.git

   where ``user123`` is replaced with your account ID.

2. Fork the submodules by navigating to the project pages:

   - `CCCma_tools <https://gitlab.science.gc.ca/CanESM/CCCma_tools>`_
   - `CanAM <https://gitlab.science.gc.ca/CanESM/CanAM>`_
   - `CanCPL <https://gitlab.science.gc.ca/CanESM/CanCPL>`_
   - `CanDIAG <https://gitlab.science.gc.ca/CanESM/CanDIAG>`_
   - `CanNEMO <https://gitlab.science.gc.ca/CanESM/CanNEMO>`_

   and repeating the above process. **Note**: if you do not do this, and
   you try to navigate to the submodules from within your fork, you will
   see a "Not Found" error, as the pages haven't been created yet.

3. (*recommended*) Disable the build feature for your forks.

   Unless you want to setup automatic builds on your forks, which requires some
   knowledge of gitlab runners, it is recommended that developers disable this 
   feature on their forks. **If developers do not do this, their forks will
   ATTEMPT to launch continuous integration pipelines in the same way the
   central repo does**. However, because a gitlab runner hasn't been setup
   for their fork, **the pipelines will ALWAYS fail**, at *no fault of the 
   developer*, producing un-needed notifications for the developer. 

   To disable this on your fork, navigate to the project settings menu, which
   is the small gear upper right-hand corner of the project dashboard, i.e.

   .. image:: /images/ForkDashboard.png
        :align: center
        :alt: Project Dashboard

   From the drop down menu, select "Edit Project"

   .. image:: /images/ForkDashboard_Settings.png
        :align: center
        :alt: Edit Project Button

   and you should now see a "Project Settings" interface. Scroll down to the
   "Feature Visibility" sub-menu and take note of the "Builds" setting:

   .. image:: /images/Feature_Visibility.png
        :align: center
        :alt: Feature Visibilty Default

   Open the drop down menu and set this to "Disabled:

   .. image:: /images/Feature_Visibility_Builds_Disabled.png
        :align: center
        :alt: Feature Visibility With Builds Disabled

   then scroll down and select "Save Changes", and with that the builds feature will
   be turned off!

   The last step is to repeat this for the submodules!

Interacting With the Main Repo (and other remotes)
--------------------------------------------------

Adding a new remote to your on-disk repo
""""""""""""""""""""""""""""""""""""""""

Fetching changes from another remote
""""""""""""""""""""""""""""""""""""

Comparing across remotes
""""""""""""""""""""""""

Updating your branches with changes from another remote
"""""""""""""""""""""""""""""""""""""""""""""""""""""""

Merging from another remote
"""""""""""""""""""""""""""

Other Considerations
--------------------

(Internal Use Only) Launching runs from your fork
"""""""""""""""""""""""""""""""""""""""""""""""""

(Internal Use Only) Retrieving old branches from pre-forking repo
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""

Allowing other developers/accounts to push to your fork
"""""""""""""""""""""""""""""""""""""""""""""""""""""""
