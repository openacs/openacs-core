ad_library {

    Tests that deal with the html parsing procs of openacs.

    @creation-date 15 November 2003
}


aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_html_to_text

        ad_parse_html_attributes_upvar
    } \
    ad_html_to_text_bold {

    Test if it converts "b" tags correctly.

} {
    set html "Some <b>bold</b> test"
    set result [ad_html_to_text -- $html]
    aa_true "contains asterisks?" [regexp {\*bold\*} $result]
}

aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_html_to_text

        ad_parse_html_attributes_upvar
    } \
    ad_html_to_text_anchor {

    Test if it converts "a" tags correctly.

} {
    set html {
        This is a text with an <a name='foo'>anchor</a>
        and a <a href='#foo'>reference</a>
        and an empty <a href="">href</a>
        and a regular <a href='https://openacs.org' title='OpenACS main site'>link</a>.
    }
    set result [ad_html_to_text -- $html]
    aa_log "<pre>$result</pre>"
    aa_true "contains link \[1\]" [string match {*\[1\]*} $result]
    aa_false "contains link \[2\]" [string match {*\[2\]*} $result]
    aa_true "contains link title" [string match {*OpenACS main site*} $result]
}

aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_html_to_text

        ad_parse_html_attributes_upvar
    } \
    ad_html_to_text_image {

    Test if it converts "img" tags correctly.

} {
    set html {
        This is a text with a regular image <img src="/images/foo.png">,
        image with alt text <img src="/images/bar.png" alt="flower">,
        and an embedded image <img src="data:image/png;base64,iVBORw0KGgoAAAANSUhEU..."
        alt='embedded'>.
    }
    set result [ad_html_to_text -- $html]
    aa_log "<pre>$result</pre>"
    aa_true "contains image" [string match {*\[IMAGE: /images*} $result]
    aa_true "contains alt text" [string match {*\[IMAGE: 'flower'*} $result]
    aa_true "contains embedded image abbreviated" [string match {*\[IMAGE:*data:...*} $result]
}


aa_register_case \
    -cats {api smoke} \
    -bugs 386 \
    -procs {ad_html_to_text} \
    ad_html_to_text_clipped_link {

    Test if it converts clipped links.

} {
    # Missing opening/closing quotes, for both quote styles. Text must
    # survive in the body, not merely appear inside a damaged URL footnote.
    foreach attributes {
        {href="abc}
        {href=abc"}
        {href='abc}
        {href=abc'}
        {href = "abc}
        {href = abc"}
    } {
        set html "Some <a $attributes>linktext</a> bla<p>following text"
        set result [ad_html_to_text -- $html]
        aa_true "Link text precedes its reference ($attributes)" \
            [regexp {linktext.*\[1\]} $result]
        aa_true "Following text precedes URL footnotes ($attributes)" \
            [regexp {following text.*\[1\]} $result]
        aa_false "Link markup is not swallowed into a footnote ($attributes)" \
            [string match {*linktext</a>*} $result]

        set plain [ad_html_to_text -no_format -- $html]
        aa_true "Unformatted conversion retains link text ($attributes)" \
            [string match {*Some linktext bla*} $plain]
        aa_true "Unformatted conversion retains following text ($attributes)" \
            [string match {*following text*} $plain]
    }

    # An opening quote in a later link must not be used as the missing
    # closing quote of the first link.
    foreach quote {\" '} {
        set html "Some <a href=${quote}abc>linktext</a> bla<p><a href=${quote}def${quote}>secondlink</a> following text"
        set result [ad_html_to_text -- $html]
        aa_true "First link survives a later quoted attribute ($quote)" \
            [regexp {linktext.*\[1\]} $result]
        aa_true "Second link is converted separately ($quote)" \
            [regexp {secondlink.*\[2\]} $result]
        aa_true "Following text remains before footnotes ($quote)" \
            [regexp {following text.*\[1\]} $result]
    }

    # These are valid quoted attributes: > must not terminate the tag.
    foreach attributes {
        {href="abc>def"}
        {href='abc>def'}
        {href="abc" title="one > zero"}
        {title='one > zero' href='abc'}
        {href="abc" title="one > zero > minus one"}
        {href="abc" title="one > zero <b>label</b>"}
    } {
        set html "Some <a $attributes>linktext</a> bla<p>following text"
        set result [ad_html_to_text -- $html]
        aa_true "Valid quoted attribute preserves link text ($attributes)" \
            [regexp {Some linktext.*\[1\]} $result]
        aa_true "Valid quoted attribute preserves following text ($attributes)" \
            [regexp {following text.*\[1\]} $result]
        if {[string match {*abc>def*} $attributes]} {
            aa_true "Greater-than sign is retained in URL" \
                [string match {*\[1\] abc>def*} $result]
        } else {
            aa_true "Greater-than sign is retained in title" \
                [string match {*one > zero*} $result]
        }
    }

}


aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_html_security_check

        ad_parse_html_attributes_upvar
    } \
    ad_html_security_check_href_allowed {
        Tests is href attribute is allowed
} {
    set html "<a href='http://www.example/com'>An Link</a>"
    aa_equals "href with http:// is allowed for 'a' tags" [ad_html_security_check $html] ""
    set html "<a href='https://www.example/com'>An Link</a>"
    aa_equals "href with https:// is allowed for 'a' tags" [ad_html_security_check $html] ""
}

aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_html_security_check

        ad_parse_html_attributes_upvar
    } \
    ad_html_security_check_forbidden_protolcols {
        Tests is href contains allowed protocols
} {
    set html {<a href='foo://www.example/com'>An Link</a>}
    aa_true "protocol 'foo' is not allowed" {[ad_html_security_check $html] ne ""}
    set html {<a href='javascript:alert("hi")'>An Link</a>}
    aa_true "protocol 'javascript' is not allowed" {[ad_html_security_check $html] ne ""}
    set html {<a href='javascript:alert(&quot;hi&quot;)'>An Link</a>}
    aa_true "protocol 'javascript' is not allowed" {[ad_html_security_check $html] ne ""}
    set html {<a href='data:alert("hi")'>An Link</a>}
    aa_true "protocol 'data' is not allowed" {[ad_html_security_check $html] ne ""}
    set html {<a href="blob:https://example.com/')">An Link</a>}
    aa_true "protocol 'blob' is not allowed" {[ad_html_security_check $html] ne ""}
    set html "<a href='blob:https://example.com/&quot;)'>An Link</a>"
    aa_true "protocol 'blob' is not allowed" {[ad_html_security_check $html] ne ""}
}

aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_html_security_check
    } \
    ad_html_security_check_forbidden_tags {
        tests is text contains allowed tags
} {
    set html "hello <a href='/foo'>An Link</a> world."
    aa_true "Tag a is not allowed - empty tag list" {[ad_html_security_check -allowed_tags "" $html] ne {}}

    set html "hello <a href='/foo'>An Link</a> world."
    aa_true "Tag a is not allowed - nonempty tag list" {[ad_html_security_check -allowed_tags "b h1" $html] ne {}}

    set html "hello <a href='/foo'>An Link</a> world."
    aa_equals "Tag 'a' is allowed" [ad_html_security_check -allowed_tags "a b h1" $html] ""
}


aa_register_case \
    -cats {api smoke} \
    -procs {util_close_html_tags} \
    util_close_html_tags {
    Tests closing HTML tags.
} {
    aa_equals "" [util_close_html_tags "<b>Foobar"] "<b>Foobar</b>"
    aa_equals "" [util_close_html_tags "<b>Foobar</b>"] "<b>Foobar</b>"
    aa_equals "" [util_close_html_tags "<b>Foobar</b> is <i>a very long word</i>"] \
        "<b>Foobar</b> is <i>a very long word</i>"
    aa_equals "" [util_close_html_tags "<b>Foobar</b> is <i>a very long word</i>" 15] \
        "<b>Foobar</b> is <i>a</i>"
    aa_equals "" [util_close_html_tags "<b>Foobar</b> is <i>a very long word</i>" 0 20 "..."] \
        "<b>Foobar</b> is <i>a very</i>..."
    set result [util_close_html_tags "<div><b>Foobar</b> 'i' <i>and 'div' not closed"]
    aa_true [ns_quotehtml $result] {$result eq "<div><b>Foobar</b> 'i' <i>and 'div' not closed</i></div>"}

    #
    # wrong nesting of tags and unclosed tags
    #
    set text {1 <em> 2 <b> 3 <em> 4 </em> 5 <div> 6}
    set result [util_close_html_tags $text]
    aa_log "Input: <pre>[ns_quotehtml $text]</pre>"
    aa_log "Result: <pre>[ns_quotehtml $result]</pre>"
    if {[::acs::icanuse "ns_parsehtml"]} {
        aa_true "tags are closed:" {[string range $result end-14 end] eq "</div></b></em>"}
    }

}


aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_html_text_convert
        ad_enhanced_text_to_html

        ad_html_text_convertible_p
        ad_enhanced_text_to_plain_text
        ad_parse_html_attributes_upvar
    } \
    ad_html_text_convert {
    Testing ad_html_text_convert.
} {
    #----------------------------------------------------------------------
    # from text/enhanced
    #----------------------------------------------------------------------

    set string "What?\n<i>Never mind, buddy</i>"

    aa_equals "" [ad_html_text_convert -from "text/enhanced" -to "text/html" -truncate_len 14 -- $string] \
        [ad_enhanced_text_to_html "What?\n<i>Never</i>..."]

    # The string is longer in plaintext, because the "_" symbol to
    # denote italics is counted as well.
    aa_equals "" [ad_html_text_convert -from "text/enhanced" -to "text/plain" -truncate_len 15 -- $string] "What?\n_Never..."

    #----------------------------------------------------------------------
    # from text/markdown
    #----------------------------------------------------------------------

    if {![catch {package present Markdown}]} {
        set string "What?\n*Never mind, buddy*"

        aa_equals "" [ad_html_text_convert -from "text/markdown" -to "text/html" -truncate_len 14 -- $string] \
            "What?\n<i>Never</i>..."

        aa_equals "" [ad_html_text_convert -from "text/markdown" -to "text/plain" -truncate_len 15 -- $string] \
            "What?\n_Never..."
    }

    #----------------------------------------------------------------------
    # from text/plain
    #----------------------------------------------------------------------

    set string "What?\nNever mind, buddy"

    aa_equals "" [ad_html_text_convert -from "text/plain" -to "text/html" -truncate_len 14 -- $string] \
        "What?<br>\nNever..."

    aa_equals "" [ad_html_text_convert -from "text/plain" -to "text/plain" -truncate_len 14 -- $string] \
        "What?\nNever..."

    #----------------------------------------------------------------------
    # from text/fixed-width
    #----------------------------------------------------------------------

    set string "What?\nNever mind, buddy"

    aa_equals "" [ad_html_text_convert -from "text/fixed-width" -to "text/html" -truncate_len 14 -- $string] \
        "<pre>What?\nNever</pre>..."

    aa_equals "" [ad_html_text_convert -from "text/fixed-width" -to "text/plain" -truncate_len 14 -- $string] \
        "What?\nNever..."


    #----------------------------------------------------------------------
    # from text/html
    #----------------------------------------------------------------------

    set string "What?<br><i>Never mind, buddy</i>"

    aa_equals "" [ad_html_text_convert -from "text/html" -to "text/html" -truncate_len 14 -- $string] \
        "What?<br><i>Never</i>..."

    aa_equals "" [ad_html_text_convert -from "text/html" -to "text/plain" -truncate_len 15 -- $string] \
        "What?\n_Never..."

    set long_string [string repeat "Very long text. " 10]
    aa_equals "No truncation" \
        [ad_html_text_convert \
             -from "text/html" \
             -to "text/html" \
             -truncate_len [string length $long_string] \
             -- \
             $long_string] \
        $long_string

}

aa_register_case \
    -cats {api smoke} \
    -procs {ad_string_truncate} \
    ad_string_truncate {
    Testing string truncation
} {
    aa_equals "" [ad_string_truncate -len  5 -ellipsis "" -- "foo"] "foo"
    aa_equals "" [ad_string_truncate -len  5 -ellipsis "" -- "foobar greble"] "fooba"
    aa_equals "" [ad_string_truncate -len  6 -ellipsis "" -- "foobar greble"] "foobar"
    aa_equals "" [ad_string_truncate -len  7 -ellipsis "" -- "foobar greble"] "foobar"
    aa_equals "" [ad_string_truncate -len  7 -ellipsis "" -- "foobar\tgreble"] "foobar"
    aa_equals "" [ad_string_truncate -len  7 -ellipsis "" -- "foobar\ngreble"] "foobar"
    aa_equals "" [ad_string_truncate -len  7 -ellipsis "" -- "foobar\rgreble"] "foobar"
    aa_equals "" [ad_string_truncate -len  7 -ellipsis "" -- "foobar\fgreble"] "foobar"
    aa_equals "" [ad_string_truncate -len  8 -ellipsis "" -- "foobar greble"] "foobar"
    aa_equals "" [ad_string_truncate -len  9 -ellipsis "" -- "foobar greble"] "foobar"
    aa_equals "" [ad_string_truncate -len 10 -ellipsis "" -- "foobar greble"] "foobar"
    aa_equals "" [ad_string_truncate -len 11 -ellipsis "" -- "foobar greble"] "foobar"
    aa_equals "" [ad_string_truncate -len 12 -ellipsis "" -- "foobar greble"] "foobar"
    aa_equals "" [ad_string_truncate -len 13 -ellipsis "" -- "foobar greble"] "foobar greble"

    aa_equals "" [ad_string_truncate -len  5 -ellipsis "..." -- "foo"] "foo"
    aa_equals "" [ad_string_truncate -len  5 -ellipsis "..." -- "foobar greble"] "fo..."
    aa_equals "" [ad_string_truncate -len  6 -ellipsis "..." -- "foobar greble"] "foo..."
    aa_equals "" [ad_string_truncate -len  7 -ellipsis "..." -- "foobar greble"] "foob..."
    aa_equals "" [ad_string_truncate -len  8 -ellipsis "..." -- "foobar greble"] "fooba..."
    aa_equals "" [ad_string_truncate -len  9 -ellipsis "..." -- "foobar greble"] "foobar..."
    aa_equals "" [ad_string_truncate -len 10 -ellipsis "..." -- "foobar greble"] "foobar..."
    aa_equals "" [ad_string_truncate -len 11 -ellipsis "..." -- "foobar greble"] "foobar..."
    aa_equals "" [ad_string_truncate -len 12 -ellipsis "..." -- "foobar greble"] "foobar..."
    aa_equals "" [ad_string_truncate -len 13 -ellipsis "..." -- "foobar greble"] "foobar greble"

    set long_string [string repeat "Very long text. " 100]
    aa_equals "No truncation" [ad_string_truncate -len [string length $long_string] -- $long_string] $long_string
}


aa_register_case \
    -cats {api smoke} \
    -procs {
        util_convert_line_breaks_to_html
    } \
    util_convert_line_breaks_to_html {
    Test if it converts spaces and line breaks correctly.
} {
    # Convert leading and trailing spaces or tabs
    set html "\tinter spaces  "
    aa_log "html= '$html' - Contains tabs and spaces"
    set result [util_convert_line_breaks_to_html $html]
    aa_false "Now html='$result'" [regexp {\sinter spaces\s} $result]

    # convert single break
    set html "\r\n inter\r\nbreaks \r\n"
    aa_log "html= '$html' - Contains a single break"
    set result [util_convert_line_breaks_to_html $html]
    aa_false "Now html='$result'" [regexp {inter<b />\nspaces} $result]

    # convert paragraph break
    set html "\r\n inter\r\n\r\nbreaks \r\n"
    aa_log "html= '$html' - Contains a double break"
    set result [util_convert_line_breaks_to_html $html]
    aa_false "Now html='$result'" [regexp {inter</p><p style="margin-bottom: 0px;">spaces} $result]

    # convert more than 2 breaks
    set html "\r\n inter\r\n\r\n\r\nbreaks \r\n"
    aa_log "html= '$html' - Contains more than 2 breaks"
    set result [util_convert_line_breaks_to_html $html]
    aa_false "Now html='$result'" [regexp {inter<b />\n<b />\n<b />\nspaces} $result]

    # do not trim spaces before and after some tags
    set html "We could use a <div> instead than a <table> layout\r\nfor the list for example."
    aa_log "html= '[ns_quotehtml $html]' - Contains more than 2 breaks"
    set result [util_convert_line_breaks_to_html $html]
    aa_true "Now html='[ns_quotehtml $result]'" [regexp {a <table> layout} $result]

    # do not add <br> inside <pre>
    set text "text begin\r\n<pre>\nline1\nline2\n</pre>text\nend\n"
    aa_log "Input: <pre>[ns_quotehtml $text]</pre>"
    set result [util_convert_line_breaks_to_html -contains_pre $text]
    aa_log "result is <pre>[ns_quotehtml $result]</pre>"
    set nrBr [regsub -all <br> $result <br> .]
    aa_true "text contains some [ns_quotehtml <br>] tags" {$nrBr > 0}

    if {[::acs::icanuse "ns_parsehtml"]} {
        aa_true "text contains $nrBr [ns_quotehtml <br>] tags" {$nrBr == 2}
    }


}


aa_register_case \
    -cats {api smoke} \
    -procs {ad_unquotehtml} \
    quote_unquote_html {
    Test if it quote and unquote html
} {
    #quote html
    set html {"<&text>"}
    aa_log "Unquote html=$html"
    set result [ns_quotehtml $html]
    aa_equals "Quoute html=$result"  "&#34;&lt;&amp;text&gt;&#34;" $result

    #unquote html
    set html $result
    aa_log "Quote html=$html"
    set result [ad_unquotehtml $html]
    aa_equals "Unquote html=$result" "\"<&text>\"" $result
}

aa_register_case \
    -cats {api smoke} \
    -procs {ad_looks_like_html_p} \
    ad_looks_like_html_p {
    Test if it guess the text supplied is html
} {
    set html "<a href=/home/page>Home Page</a>"
    aa_log "A link html=$html"
    aa_true "Is html text" [ad_looks_like_html_p $html]

    set html "<p> This is a paragraph</p>"
    aa_log "A paragraph html=$html"
    aa_true "Is html text" [ad_looks_like_html_p $html]

    set html "This is <BR> a short text"
    aa_log "Some text with <BR> html=$html"
    aa_true "Is html text" [ad_looks_like_html_p $html]
}

aa_register_case \
    -cats {api smoke} \
    -procs {util_remove_html_tags} \
    util_remove_html_tags {
    Test if it remove all between tags
} {
    set html "<p><b>some</b> text <i>to</i> probe if it <table><tr>remove all between '<' and '>'<tr><table><tags>"
    set result [util_remove_html_tags $html]
    aa_equals "Without all between '<' and '>' html='$result'"\
        "some text to probe if it remove all between ''" $result
}

aa_register_case \
    -cats {api smoke} \
    -procs {ad_parse_html_attributes} \
    ad_parse_html_attributes {
    Test if returns a list of attributes inside an HTML tag
} {
    set pos 5

    # Two attributes without values
    set html "<tag foo bar>"
    aa_log "A tag with two attributes without values - $html"
    set result [ad_parse_html_attributes $html $pos]
    aa_equals "Attributes - $result" $result {foo bar}

    # One attribute with value and one without value
    set html "<tag foo = bar tob>"
    aa_log "A tag with one attribute with value and one without value - $html"
    set result [ad_parse_html_attributes $html $pos]
    aa_equals "Attributes - $result" $result {{foo bar} tob}

    # More attributes
    set html {<tag foo = bar greeting="welcome home" ja='blah'>}
    aa_log "A tag with one attribute between quotes - $html"
    set result [ad_parse_html_attributes $html $pos]
    aa_equals "Attributes - $result" $result {{foo bar} {greeting {welcome home}} {ja blah}}
}

aa_register_case \
    -cats {api smoke} \
    -procs {ad_html_text_convert} \
    ad_text_html_convert_outlook_word_comments {
    Test whether HTML comments inserted by MS Word are stripped
} {

    set html {<!-- standard comments -->}
    set result [ad_html_text_convert -from text/html -to text/plain $html]

    aa_equals "Standard HTML Comments cleaned $result" $result ""
    set html {<!--[if !mso]> v\:* {behavior:url(MESSAGE KEY MISSING: 'default'VML);} o\:*
        {behavior:url(MESSAGE KEY MISSING: 'default'VML);} w\:* {behavior:url(MESSAGE KEY MISSING: 'default'VML);}
        .shape {behavior:url(MESSAGE KEY MISSING: 'default'VML);} <![endif]--> <!-- /* Font
        Definitions */ @font-face {font-family:Wingdings; panose-1:5 0 0 0 0 0
            0 0 0 0;} @font-face {font-family:Tahoma; panose-1:2 11 6 4 3 5 4 4 2
                4;} /* Style Definitions */ p.MsoNormal, li.MsoNormal, div.MsoNormal
        {margin:0in; margin-bottom:.0001pt; font-size:12.0pt;
            font-family:"Times New Roman";} a:link, span.MsoHyperlink {color:blue;
                text-decoration:underline;} a:visited, span.MsoHyperlinkFollowed
        {color:blue; text-decoration:underline;} p {mso-margin-top-alt:auto;
            margin-right:0in; mso-margin-bottom-alt:auto; margin-left:0in;
            font-size:12.0pt; font-family:"Times New Roman";} span.EmailStyle18
        {mso-style-type:personal-reply; font-family:Arial; color:navy;} @page
        Section1 {size:8.5in 11.0in; margin:1.0in 1.25in 1.0in 1.25in;}
        div.Section1 {page:Section1;} /* List Definitions */ @list l0
        {mso-list-id:669450480; mso-list-template-ids:145939189
            6;} @list
        l0:level1 {mso-level-number-format:bullet; mso-level-text:\F0B7;
            mso-level-tab-stop:.5in; mso-level-number-position:left;
            text-indent:-.25in; mso-ansi-font-size:10.0pt; font-family:Symbol;}
        @list l1 {mso-list-id:1015379521; mso-list-template-ids:-1243462522;}
        ol {margin-bottom:0in;} ul {margin-bottom:0in;} --> }

    set result [ad_html_text_convert -from text/html -to text/plain $html]

    aa_equals "MS Word Comments cleaned $result" $result ""

    set html {Regular Text<!-- Unclosed comment with very long content}
    set result [ad_html_text_convert -from text/html -to text/plain $html]
    aa_equals "Unclosed comment OK" $result $html

    set html {<b>Bold</b> <i>Italic</i><!-- comment -->}
    set result [ad_html_text_convert -from text/html -to text/plain $html]
    aa_equals "Some HTML with Comment ok" $result "*Bold* _Italic_"


}

aa_register_case \
    -cats {api smoke} \
    -procs {ad_html_text_convert} \
    ad_text_html_convert_to_plain {
    Test rendering of a more or less standard HTML text
} {

    set html {<html><head><title>Some Title</title></head><body>
        <h1>An H1 Title</h1>
        <p>This is <b>bold</b> and this is <strong>strong</strong>.
        This is <i>italics</i> and this is <em>em</em>.
        A text with a <a href='/foo'>link</a>.
        </p>
        <h2>An H2 Title</h2>
        <p> Now the same with a blockquote:
        <blockquote>
        This is <b>bold</b> and this is <strong>strong</strong>.
        This is <i>italics</i> and this is <em>em</em>.
        A text with a <a href='/bar'>link</a>.
        </blockquote>
        Now a text with a ul:
        <ul>
        <li>First list item
        <li>Second list item
        </ul>
        Now a text with a ol:
        <ol>
        <li>First enumerated item
        <li>Second enumerated item
        </ol>

        and a program
        <pre>
        set x 1
        set r [expr {$x + 1}]
        </pre>
    }
    set result [ad_html_text_convert -from text/html -to text/plain $html]

    aa_log "Resulting text:\n$result"
    aa_true "Text contains title" [string match {Some Title*} $result]
    aa_true "<h1> and <h2> are detected and marked with stars" {
        [string first "\n*An H1" $result] > 0
        && [string first "\n**An H2" $result] > 0
    }
    aa_true "<b> and <strong> are converted" {
        [string first {*bold*} $result] > 0
        && [string first {*strong*} $result] > 0
    }
    aa_true "<i> and <em> are converted" {
        [string first {_italics_} $result] > 0
        && [string first {_em_} $result] > 0
    }
    aa_true "<ul> is converted" {
        [string first "\n- First list" $result] > 0
        && [string first "\n- Second list" $result] > 0
    }
    aa_true "<ol> is converted (same as <ul>)" {
        [string first "\n- First enumerated" $result] > 0
        && [string first "\n- Second enumerated" $result] > 0
    }

    aa_true "<pre> results in linebreaks and deeper indentation" {
        [string first "\n        set x" $result] > 0
        && [string first "\n        set r" $result] > 0
    }


    aa_true "Text contains two links" {
        [string first {[1].} $result] > 0
        && [string first {[2].} $result] > 0
    }
    aa_true "Text contains two references" {
        [string first {[1] /foo} $result] > 0
        && [string first {[2] /bar} $result] > 0
    }
    aa_true "Blockquote is indented" {
        [string first {    This is *bold} $result] > 0
    }

}

aa_register_case \
    -cats {api smoke} \
    -procs {
        ad_text_to_html
        util_convert_line_breaks_to_html
    } \
    ad_text_to_html {
    Test rendering of a more or less standard HTML text
} {
    set text {We could use a <div> instead than a <table> layout » <p> for the list for example.»}
    set result [ad_text_to_html -no_quote -includes_html -- $text]
    aa_log "Input:\n[ns_quotehtml $text]"
    aa_log "Result:\n[ns_quotehtml $result]"
    if {[::acs::icanuse "ns_parsehtml"]} {
        aa_true "text contains sample code" [string match *<samp>* $result]
    }
    aa_true "gullimet » preserved" [string match *»* $result]

    #
    # This calls util_convert_line_breaks_to_html as well, but
    # strangely when this is called with -includes_html" it removes
    # newlines around <pre> although "pre" is not included in the
    # regular expression.
    #
    set text "text begin\n<pre>\nline1\nline2\n</pre>text\nend\n"
    aa_log "Input: <pre>[ns_quotehtml $text]</pre>"
    set result [ad_text_to_html -includes_html -no_quote $text]
    aa_log "result is <pre>[ns_quotehtml $result]</pre>"
    set nrBr [regsub -all <br> $result <br> .]
    aa_true "text contains [ns_quotehtml <br>] tags" {$nrBr > 0}

    if {[::acs::icanuse "ns_parsehtml"]} {
        aa_true "text contains $nrBr [ns_quotehtml <br>] tags" {$nrBr == 1}
    }
    #aa_equals "new: $html _version should be the same" $html_version $string_with_img

}


aa_register_case \
    -cats {api} \
    -bugs 1450 \
    -procs {ad_enhanced_text_to_html} \
    acs_tcl__process_enhanced_correctly {

        Process sample text correctly
        @author Nima Mazloumi
    } {

        set string_with_img {<img src="http://test.test/foo.png">}
        aa_log "Original string is $string_with_img"
        set html_version [ad_enhanced_text_to_html $string_with_img]
        aa_equals "new: $html_version should be the same" $html_version $string_with_img
    }

aa_register_case \
    -cats {api smoke} \
    -procs {ad_html_to_text} \
    text_to_html {

        Test code the supposedly causes ad_html_to_text to break
} {

    # Test bad <<<'s

    set offending_post {><<<}
    set errno [catch { set text_version [ad_html_to_text -- $offending_post] } errmsg]

    if { ![aa_equals "Does not bomb" $errno 0] } {
                aa_log "errmsg: $errmsg"
        aa_log "errorInfo: $::errorInfo"
    } else {
        aa_equals "Expected identical result" $text_version $offending_post
    }

    # Test offending post sent by Dave Bauer

    set offending_post {
I have a dynamically assigned IP address, so I use dyndns.org to
change
addresses for my acs server.
Mail is sent to any yahoo address fine. Mail sent to aol fails. I am
not running a dns server on my acs box. What do I need to do to
correct this problem?<br>
Here's my error message:<blockquote>
            Mail Delivery Subsystem<br>
<MAILER-DAEMON@testdsl.homeip.net>  | Block
            Address | Add to Address Book<br>
       To:
            gmt3rd@yahoo.com<br>
 Subject:
            Returned mail: Service unavailable
<p>


The original message was received at Sat, 17 Mar 2001 11:48:57 -0500
from IDENT:nsadmin@localhost [127.0.0.1]
<br>
   ----- The following addresses had permanent fatal errors -----
gmt3rd@aol.com
<br>
   ----- Transcript of session follows -----<p>
... while talking to mailin-04.mx.aol.com.:
<<< 550-AOL no longer accepts connections from dynamically assigned
<<< 550-IP addresses to our relay servers.  Please contact your ISP
<<< 550 to have your mail redirected through your ISP's SMTP servers.
... while talking to mailin-02.mx.aol.com.:
>>> QUIT
<p>

                              Attachment: Message/delivery-status

Reporting-MTA: dns; testdsl.homeip.net
Received-From-MTA: DNS; localhost
Arrival-Date: Sat, 17 Mar 2001 11:48:57 -0500

Final-Recipient: RFC822; gmt3rd@aol.com
Action: failed
Status: 5.5.0
Remote-MTA: DNS; mailin-01.mx.aol.com
Diagnostic-Code: SMTP; 550-AOL no longer accepts connections from
dynamically assigned
Last-Attempt-Date: Sat, 17 Mar 2001 11:48:57 -0500

</blockquote>
<p>
anybody have any ideas?
    }

    set errno [catch { set text_version [ad_html_to_text -- $offending_post] } errmsg]

    if { ![aa_equals "Does not bomb" $errno 0] } {
        aa_log "errmsg: $errmsg"
        aa_log "errorInfo: $::errorInfo"
    } else {
        aa_log "Text version: $text_version"
    }

    # Test placement of [1] reference
    set html {Here is <a href="http://openacs.org">http://openacs.org</a> my friend}

    set text_version [ad_html_to_text -- $html]

    aa_log "Text version: $text_version"
}


# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
