# This template receives n from its caller.
if {![info exists n]} {
    ns_returnnotfound
    ad_script_abort
}

set one_less [expr {$n - 1}]
set two_less [expr {$n - 2}]
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
