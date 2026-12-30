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

aa_register_case -cats {api} -procs {
    content::symlink::delete
} content_symlink_delete_invalid_id {
    Reject malformed symlink IDs before calling the database.
} {
    aa_stub db_string {error "Unexpected database lookup"}
    aa_stub package_exec_plsql {error "Unexpected database deletion"}

    foreach symlink_id {"" " " not-an-id 1.5 0x10 2147483648 -2147483649} {
        set code [catch {content::symlink::delete -symlink_id $symlink_id} result options]
        aa_true "Reject symlink ID [list $symlink_id] before SQL" {
            $code == 1 && [dict get $options -errorcode] eq {OPENACS CONTENT_SYMLINK INVALID_ID}
        }
    }
}

aa_register_case -cats {api db} -procs {
    content::symlink::delete
    content::symlink::new
} content_symlink_delete {
    Delete a symlink without deleting its target, and protect other content items.
} {
    aa_run_with_teardown -rollback -test_code {
        set folder_id [content::folder::new -name "symlink-test-[ad_generate_random_string]"]
        foreach type {content_revision content_symlink} {
            content::folder::register_content_type -folder_id $folder_id -content_type $type
        }
        set target_id [content::item::new -parent_id $folder_id -name target]
        set symlink_id [content::symlink::new -parent_id $folder_id -target_id $target_id -name link]

        set code [catch {content::symlink::delete -symlink_id $target_id} result options]
        aa_true "The Tcl API rejects a non-symlink item" {
            $code == 1 && [dict get $options -errorcode] eq {OPENACS CONTENT_SYMLINK NOT_FOUND}
        }

        # Direct database callers must not be able to delete a non-symlink either.
        package_exec_plsql -var_list [list [list symlink_id $target_id]] content_symlink del
        aa_equals "Direct database deletion preserves the target" [db_string num_targets {
            select count(*) from cr_items where item_id = :target_id
        }] 1

        content::symlink::delete -symlink_id $symlink_id
        aa_equals "The symlink item was deleted" [db_string num_link_items {
            select count(*) from cr_items where item_id = :symlink_id
        }] 0
        aa_equals "The target survived symlink deletion" [db_string target_survives {
            select count(*) from cr_items where item_id = :target_id
        }] 1

        set code [catch {content::symlink::delete -symlink_id $symlink_id} result options]
        aa_true "The Tcl API reports a missing symlink" {
            $code == 1 && [dict get $options -errorcode] eq {OPENACS CONTENT_SYMLINK NOT_FOUND}
        }

        set symlink_id [content::symlink::new -parent_id $folder_id -target_id $target_id -name orphan]
        db_dml remove_symlink_row {delete from cr_symlinks where symlink_id = :symlink_id}
        package_exec_plsql -var_list [list [list symlink_id $symlink_id]] content_symlink del
        aa_equals "Database cleanup can remove a symlink item without its link row" [db_string num_orphans {
            select count(*) from cr_items where item_id = :symlink_id
        }] 0
    }
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
