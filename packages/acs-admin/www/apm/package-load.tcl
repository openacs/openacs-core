ad_page_contract {
    Loads a package from a URL into the package manager.
    @author Bryan Quinn (bquinn@arsdigita.com)
    @creation-date September 1 2000
    @cvs-id $Id$
} {
}

security::csrf::new


set title "Load a New Package"
set context [list [list "/acs-admin/apm/" "Package Manager"] $title]




# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
