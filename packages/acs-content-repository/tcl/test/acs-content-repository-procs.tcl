ad_library {
    Automated tests.

    @author Joel Aufrecht
    @creation-date 2 Nov 2003
    @cvs-id $Id$
}

#
# This test could be used to make sure binaries in use in the code are
# actually available to the system.
#
# aa_register_case -cats {
#     smoke production_safe
# } -procs {
#     image::identify_binary
#     image::convert_binary
# } acs_content_repository_exec_dependencies {
#     Test external command dependencies for this package.
# } {
#     foreach cmd [list \
#                      [::image::identify_binary] \
#                      [::image::convert_binary]
#                     ] {
#         aa_true "'$cmd' is executable" [file executable $cmd]
#     }
# }

aa_register_case \
    -cats {smoke api db} \
    -procs {
        ad_generate_random_string
        content::keyword::delete
        content::keyword::get_children
        content::keyword::new
    } \
    acs_content_repository_trivial_smoke_test {
    Minimal smoke test.
} {

    aa_run_with_teardown \
        -rollback \
        -test_code {
            # initialize random values
            set name [ad_generate_random_string]
            set name_2 [ad_generate_random_string]

            # there is no function in the API to directly retrieve a key
            # so instead we have to create a child of another and then
            # retrieve the parent's child

            set new_keyword_id [content::keyword::new -heading $name]
            aa_true "created a new content_keyword" {[info exists new_keyword_id] && $new_keyword_id ne ""}

            set new_keyword_id_2 [content::keyword::new -heading $name_2 -parent_id $new_keyword_id]
            aa_true "created a child content_keyword" {[info exists new_keyword_id_2] && $new_keyword_id_2 ne ""}

            set children [content::keyword::get_children -parent_id $new_keyword_id ]
            aa_true "child is returned" [string match "*$new_keyword_id_2*" $children]

            set delete_result [content::keyword::delete -keyword_id $new_keyword_id_2]

            set children_after_delete [content::keyword::get_children -parent_id $new_keyword_id ]
            aa_true "child is not returned after deletion" ![string match "*$new_keyword_id_2*" $children_after_delete]

            # teardown doesn't seem to eliminate this:
            set delete_result [content::keyword::delete -keyword_id $new_keyword_id]

            # would test that delete works but there's no relevant function in the API
        }
}

aa_register_case -cats {api db} -procs {
    content::type::register_child_type
} content_type_register_child_type_relation_tag {
    Default omitted and empty child relation tags to generic and preserve explicit tags.
} {
    aa_run_with_teardown -rollback -test_code {
        set parent_type content_revision
        set child_type image

        foreach {description tag_args expected_tag min_n} {
            "Omitted relation tag" {} generic 1
            "Empty relation tag" {-relation_tag ""} generic 2
            "Explicit relation tag" {-relation_tag thumbnail} thumbnail 3
        } {
            content::type::register_child_type \
                -parent_type $parent_type -child_type $child_type -min_n $min_n {*}$tag_args

            aa_equals $description [db_string registered_tag {
                select relation_tag
                from cr_type_children
                where parent_type = :parent_type
                  and child_type = :child_type
                  and relation_tag = :expected_tag
                  and min_n = :min_n
            } -default ""] $expected_tag
        }

        if {[db_type] eq "postgresql"} {
            db_exec_plsql register_literal_empty_tag {
                select content_type__register_child_type(:parent_type, :child_type, '', 0, null)
            }
            aa_equals "Direct PostgreSQL calls can still store a literal empty tag" [db_string empty_tag_count {
                select count(*)
                from cr_type_children
                where parent_type = :parent_type and child_type = :child_type and relation_tag = ''
            }] 1
        }
    }
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
