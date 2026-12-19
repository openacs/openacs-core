ad_page_contract {
    Export messages from the database to catalog files.

    @author Peter Marklund
} {
    {locale:word,multiple ""}
    {package_key:token ""}
    {return_url:localurl "/acs-lang/admin"}
}

set page_title "Export messages"

if { ![acs_user::site_wide_admin_p] } {
    ad_return_warning "Permission denied" "Sorry, only site-wide administrators are allowed to export messages from the database to catalog files."
    ad_script_abort
}

if {![lang::catalog::exportable_p $package_key]} {
    ad_return_complaint 1 [ns_quotehtml [_ acs-lang.Catalog_export_not_supported]]
    ad_script_abort
}

set export_result [lang::catalog::export \
    -package_key $package_key \
    -locales $locale]
set skipped_packages [dict get $export_result skipped_packages]

set catalog_dir [lang::catalog::package_catalog_dir $package_key]

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
