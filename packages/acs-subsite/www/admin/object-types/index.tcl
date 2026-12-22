ad_page_contract {

    Home page for OpenACS Object Type administration

    @author Yonatan Feldman (yon@arsdigita.com)
    @creation-date August 13, 2000
    @cvs-id $Id$

} {}

set doc(title) "Object Type Hierarchical Index"
set context [list "Object Type Hierarchical Index"]

template::head::add_css -href /resources/acs-subsite/object-type-tree.css

set children_by_type {}
set names_by_type {}
db_foreach object_type_tree {
    select object_type, supertype, pretty_name
    from acs_object_types
    order by lower(pretty_name), object_type
} {
    dict lappend children_by_type $supertype $object_type
    dict set names_by_type $object_type $pretty_name
}
set object_type_hierarchy [subsite::object_type_tree $children_by_type $names_by_type ""]

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
