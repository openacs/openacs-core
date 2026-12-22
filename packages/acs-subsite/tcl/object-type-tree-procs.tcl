ad_library {
    Render the subsite administration object type index.
}

ad_proc -private subsite::object_type_tree {children_by_type names_by_type parent} {
    Render nested object type lists. The empty parent denotes the roots.
} {
    if {![dict exists $children_by_type $parent]} {
        return ""
    }
    set html "<ul>"
    foreach object_type [dict get $children_by_type $parent] {
        set name [ns_quotehtml [lang::util::localize [dict get $names_by_type $object_type]]]
        set url [ns_quotehtml [export_vars -base one {object_type}]]
        set link "<a href=\"$url\">$name</a>"
        if {[dict exists $children_by_type $object_type]} {
            # Start with the roots open so the first level is visible.
            set open [expr {$parent eq "" ? " open" : ""}]
            append html "<li><details$open><summary>$link</summary>" \
                [subsite::object_type_tree $children_by_type $names_by_type $object_type] \
                "</details></li>"
        } else {
            append html "<li class=\"object-type-tree-leaf\">$link</li>"
        }
    }
    append html "</ul>"
    return $html
}

#
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
