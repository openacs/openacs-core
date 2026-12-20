# Decide, whether we want to include calling-info based on static
# analysis in the procdoc structure (what function calls what other
# functions). This calling-info is just relevant for developer
# instances. The computation of the calling-info is not blazingly
# fast, so just do it when needed.
#
# To activate the computation of calling-info, add a section like the
# following to your NaviServer config file. Note that the
# calling-info is not necessarily complete (it is not always possible
# to derive call calls from the static analysis), also direct calls
# from web pages are not included.
#
# ns_section ns/server/${server}/acs/acs-api-browser
#         ns_param IncludeCallingInfo true
#
if {[parameter::get_from_package_key \
        -package_key acs-api-browser \
        -parameter IncludeCallingInfo \
        -default false]} {
    ad_schedule_proc -thread t -once t 1 ::api_add_calling_info_to_procdoc
}

# When xotcl-core is enabled, update the OO documentation for
# automatically-generated api
if {[namespace which ::xo::api] ne ""} {
    ::xo::api update_object_doc "" ::acs::db::[::acs::dc cget -driver]-[::acs::dc cget -backend] ""
}

# Check unresolved references after NX has registered its method documentation.
ad_schedule_proc -thread t -once t -all_servers t 1 ::api_finish_proc_doc_startup

# Keep remote documentation lookups off connection workers.
ad_schedule_proc -thread t -once t -all_servers t 1 ::apidoc::refresh_doc_indexes
ad_schedule_proc -thread t -all_servers t 3600 ::apidoc::refresh_doc_indexes

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
