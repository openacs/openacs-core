ad_library {Regression tests for explicitly supplied MIME alternatives.}

aa_register_case -cats {api smoke production_safe} -bugs {2227} -procs {
    acs_mail_lite::utils::build_body
} acs_mail_lite_explicit_alternatives {
    Verify that ACS Mail Lite retains both supplied alternatives when building MIME.
} {
    set text "Texte en fran\u00e7ais"
    set html "<p>Ein anderer Text</p>"
    set token [lindex [acs_mail_lite::utils::build_body \
                           -mime_type multipart/alternative -- [list $text $html]] 0]
    try {
        aa_equals "Multipart media type" [mime::getproperty $token content] multipart/alternative
        lassign [mime::getproperty $token parts] text_token html_token
        aa_equals "Plain-text content type" [mime::getproperty $text_token content] text/plain
        aa_equals "HTML content type" [mime::getproperty $html_token content] text/html
        aa_equals "Original plain-text body" [encoding convertfrom utf-8 [mime::getbody $text_token]] $text
        aa_equals "Original HTML body" [encoding convertfrom utf-8 [mime::getbody $html_token]] $html
    } finally {
        mime::finalize $token -subordinates all
    }
    aa_true "A pair of alternatives is required" [catch {
        acs_mail_lite::utils::build_body -mime_type multipart/alternative -- [list $text]
    }]
}
