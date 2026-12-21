<style>
/* Keep these rules in sync with lib/reading-style.adp and the
 * www/openacs.css and www/xml/openacs.css stylesheet copies.
 * The site header and global navigation retain their theme styling.
 */
.navheader ~ :is(.book, .part, .chapter, .sect1, .section,
    .appendix, .preface, .reference, .refentry, .article,
    .glossary, .bibliography, .index, .toc),
.acs-docs-index {
    box-sizing: border-box;
    width: 100%;
    max-width: 1280px;
    min-width: 0;
    margin-inline: auto;
    padding-inline: 24px;
    font-size: 16px;
    line-height: 1.55;
    overflow-wrap: anywhere;
}

/* Constrain prose independently of examples and tables. */
.navheader ~ :is(.book, .part, .chapter, .sect1, .section,
    .appendix, .preface, .reference, .refentry, .article,
    .glossary, .bibliography, .index, .toc) :is(p, .itemizedlist, .orderedlist, .variablelist, .procedure) {
    max-width: 90ch;
}

.navheader ~ :is(.book, .part, .chapter, .sect1, .section,
    .appendix, .preface, .reference, .refentry, .article,
    .glossary, .bibliography, .index, .toc) pre {
    box-sizing: border-box;
    max-width: 100%;
    margin-inline: 0;
    overflow-x: auto;
    white-space: pre;
    overflow-wrap: normal;
    word-break: normal;
    font-size: 0.875em;
    line-height: 1.4;
}

/* Match the neutral inline-code styling used by the XoWiki cookbook. */
.navheader ~ :is(.book, .part, .chapter, .sect1, .section,
    .appendix, .preface, .reference, .refentry, .article,
    .glossary, .bibliography, .index, .toc) code,
.acs-docs-index code {
    padding: 0.1em 0.3em;
    border: 0;
    border-radius: 3px;
    background: #f2f4f7;
    color: inherit;
    font-family: Menlo, Monaco, Consolas, "Courier New", monospace;
    font-size: 0.9em;
}

/* Code examples retain their block styling and horizontal scrolling. */
.navheader ~ :is(.book, .part, .chapter, .sect1, .section,
    .appendix, .preface, .reference, .refentry, .article,
    .glossary, .bibliography, .index, .toc) pre code,
.acs-docs-index pre code {
    padding: 0;
    border: 0;
    border-radius: 0;
    background: transparent;
    color: inherit;
    font-family: inherit;
    font-size: inherit;
    white-space: inherit;
}

/* Align chapter navigation with the article's inner edges. */
.navheader,
.navfooter {
    box-sizing: border-box;
    display: table;
    width: calc(100% - 48px);
    max-width: 1232px;
    margin-inline: auto;
    border-top: 1px dashed #ddd;
    border-bottom: 1px dashed #ddd;
    padding-block: 5px;
    font-size: 16px;
}

/* Keep navigation labels and titles inside their available columns. */
.navheader > span,
.navfooter > span {
    display: table-cell;
    box-sizing: border-box;
    overflow-wrap: anywhere;
}

.navheader > .docs-nav-prev,
.navheader > .docs-nav-next {
    width: 20%;
}

.navheader > .docs-nav-center {
    width: 60%;
}

.navfooter > .docs-nav-prev,
.navfooter > .docs-nav-next {
    width: 40%;
}

.navfooter > .docs-nav-center {
    width: 20%;
}

.docs-nav-prev {
    text-align: left;
    padding-left: 20px;
}

.docs-nav-center {
    text-align: center;
}

.docs-nav-next {
    text-align: right;
    padding-right: 20px;
}

.acs-docs-index-columns {
    display: grid;
    grid-template-columns: minmax(0, 2fr) minmax(0, 1fr);
    gap: 32px;
    align-items: start;
}

.acs-docs-index-columns > * {
    min-width: 0;
}

.acs-docs-index details {
    margin-block: 0.75em;
}

.acs-docs-index summary {
    display: list-item;
    list-style-position: inside;
    padding-block: 0.4em;
    font-weight: bold;
    cursor: pointer;
}

.acs-docs-index summary:focus-visible {
    outline: 2px solid currentColor;
    outline-offset: 3px;
}

.acs-docs-index details > :not(summary) {
    margin-inline-start: 1em;
}

/* Move desktop Prev/Next controls beyond the article's inner edges. */
@media (min-width: 769px) {
    .docs-nav-prev { padding-left: 0; }
    .docs-nav-next { padding-right: 0; }

    /* Extend both rows and their dotted borders to the arrow controls. */
    .navheader,
    .navfooter {
        width: calc(100% - 16px);
        max-width: 1264px;
    }

    .docs-nav-prev > .arrow_box-left { left: 0; }
    .docs-nav-next > .arrow_box { right: 0; }

    /* Omit the invisible outer halves of the arrowhead borders so
     * their boxes do not extend beyond the page on smaller desktops.
     */
    :is(.navheader, .navfooter) .arrow_box::before,
    :is(.navheader, .navfooter) .arrow_box::after {
        border-right-width: 0;
    }

    :is(.navheader, .navfooter) .arrow_box-left::before,
    :is(.navheader, .navfooter) .arrow_box-left::after {
        border-left-width: 0;
    }
}

@media (max-width: 48rem) {
    .navheader ~ :is(.book, .part, .chapter, .sect1, .section,
    .appendix, .preface, .reference, .refentry, .article,
    .glossary, .bibliography, .index, .toc),
    .acs-docs-index {
        padding-inline: 16px;
    }

    .navheader,
    .navfooter {
        width: calc(100% - 32px);
    }

    /* Put the chapter title above Prev/Next on narrow screens. */
    .navheader,
    .navfooter {
        display: grid;
        grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
        gap: 8px;
    }

    .navheader > :is(.docs-nav-prev, .docs-nav-center, .docs-nav-next),
    .navfooter > :is(.docs-nav-prev, .docs-nav-center, .docs-nav-next) {
        width: auto;
        min-width: 0;
    }

    .navheader > .docs-nav-center,
    .navfooter > .docs-nav-center {
        grid-column: 1 / -1;
        grid-row: 1;
    }

    .acs-docs-index-columns {
        grid-template-columns: minmax(0, 1fr);
        gap: 16px;
    }
}
</style>
