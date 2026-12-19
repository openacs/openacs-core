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

    .acs-docs-index-columns {
        grid-template-columns: minmax(0, 1fr);
        gap: 16px;
    }
}
</style>
