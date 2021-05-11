
Fortran Style Guide 
===================

``CanESM`` largely adopts the Fortran style guidelines used for ``CLASSIC``
`model <https://cccma.gitlab.io/classic_pages/info/conventions/>`_,
with the following exceptions:

1. ``camelCase`` is not required; ``snake_case`` is allowed
2. Indentation blocks can be 2 or 4 spaces, but new code must follow the
   convention used within an individual source code file.

The source code is now required to use the free-form
format introduced in `Fortran 90 <https://en.wikipedia.org/wiki/Fortran#Fortran_90>`_;
fixed form (Fortran Fortran 77 and earlier) code will not be accepted.

Style Enforcement
^^^^^^^^^^^^^^^^^
As of the release of ``5.1rc1``, all code within ``CanAM`` was updated to free-format
Fortran and checked for compliance with the ``CLASSIC`` style guidelines with the 
two exceptions noted above. All new code contribution are examined

- automatically by a code analysis tool (referred to as a linter) that checks for most
  style violations
- manually during merge request review

.. note::
   Contributions with style violations will **not** be accepted into the main branch

Notable differences
^^^^^^^^^^^^^^^^^^^

For most CanAM developers, the following is a brief (not exhaustive) guide to the more
pervasive style changes:

#. Use free-format Fortran and not fixed form.

   * Denoting comments

     * Comment lines can be initiated anywhere and are denoted by ``!``
     * A ``C`` or ``*`` in column 1 is **not** a valid way of indicating a comment line

   * Lines can now be longer than 72 characters (the style guide specifies 120 characters).

     * ``&`` is the character which denotes that the current line continues to the next
     * Putting a continuation character in column 6 **does not** continue the previous line

      .. code-block:: fortran

           call mysub( foo,   ! WRONG
               1       bar, 
               &       faz,
               +       baz ) 

           call mysub( foo, & ! Correct!
                       bar, & 
                       faz, &
                       baz )

   * **No arithmetic** ``if`` **statements** of the form ``if (arith_expr) lable1, lable2, lable3`` 
     - logical ``if`` statements should be used instead.

      .. code-block:: fortran

           ! An arithmetic if statement - WRONG
               if (x) 100, 110, 120
           100 print*, "X is negative"
               go to 200
           110 print*, "X is zero"
               go to 200
           120 print*, "X is positive"
           200 continue

           ! A logical if statement - CORRECT
           if (x < 0) then
              print*, "X is negative"
           else if (x == 0) then
              print*, "X is zero"
           else
              print*, "X is positive"
           end if

#. Developers should **no longer work in ALL CAPS**, and instead use lowercase to improve readability for other
   developers. 

#. All variables must be explicitly typed.

   * Programs, modules, and interfaces must contain ``implicit none``
   * Subroutines and functions outside of modules must have ``implicit none``
   * Custom implicit rules (e.g. ``implicit real, (a-b)`` are not allowed)

#. Variables in a subroutine or function signature* must be declared on their own line
   with explicit type, ``intent``, and documentation

   .. code-block:: fortran

       !> Returns the pressure at a given layer
       subroutine mysub(foo, bar, baz)
         integer, intent(in   ) :: foo !< The vertical model index \f$[unitless]\f$
         real,    intent(  out) :: bar !< Pressure of the layer foo \f$[Pa]\f$
         logical, intent(inout) :: baz !< If true, `bar` is defined at the interface, otherwise
                                       !! at the midpoint of the cell.
       end subroutine mysub

   * "*signature*" refers to the variables/objects sent in through the ``subroutine``/``function`` call

#. Array variables should be declared using the ``dimension`` attribute

   .. code-block:: fortran

      real :: array(ni,nj,nk)            ! WRONG
      real, dimension(ni,nj,nk) :: array ! Correct

#. Variables must be declared using ``::`` to separate the variable type and name, e.g.

   .. code-block:: fortran

       integer foo    ! WRONG
       integer :: foo ! Correct

#. No new Holleriths can be introduced.

#. No new ``go to`` statements can be added.

   * with the new standards, it has become highly recommended that ``go to`` statements are avoided, and
     thus *new* instances of ``go to``\s will not be accepted in any new ``CanAM`` code. 

   * if working within a pre-existing looping structure and wish to use ``go to`` to skip some code
     within the loop, see Fortran's ``cycle`` or ``exit`` commands. For other situations, developers
     will need to reconsider the control flow of their program. Different branching/loop structures
     should be used to avoid the need for these statements. For additional guidance on these structures
     see ``Fortran - Loops`` and ``Fortran - Decisions`` 
     `here <https://www.tutorialspoint.com/fortran/index.htm>`_

Notes on Newer Fortran Standards
--------------------------------
It should be noted that while Fortran 90 represents a major revision to Fortran
standards *there have been further revisions to the language* since, with the most
recent standard being published in 2018. Specifically, further revisions to the standard
include:

- `Fortran 95 <https://en.wikipedia.org/wiki/Fortran#Fortran_95>`_
- `Fortran 2003 <https://en.wikipedia.org/wiki/Fortran#Fortran_2003>`_
- `Fortran 2008 <https://en.wikipedia.org/wiki/Fortran#Fortran_2008>`_
- `Fortran 2018 <https://en.wikipedia.org/wiki/Fortran#Fortran_2018>`_

Unlike the change from Fortran 77 to Fortran 90, the syntax of the language remains similar
between all the standards. All standards subsequent to Fortran 90 are fully backwards compatible
with the primary differences being the inclusion of new features which include
support for more object-oriented programming, portability across machines, and interoperability
with C. Developers are encouraged to learn more about these standards and incorporate them where
appropriate in their own development.
