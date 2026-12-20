-- Bug #870: locale-specific page direction.

alter table ad_locales add direction varchar2(3) default 'ltr' not null
    constraint ad_locale_direction_ck check (direction in ('ltr','rtl'));

-- Initialize the standard right-to-left languages, including legacy Hebrew codes.
-- Direction remains a per-locale setting, editable for script variants.
update ad_locales set direction = 'rtl'
 where language in ('ar', 'ara', 'he', 'heb', 'iw', 'fa', 'fas', 'per', 'ur', 'urd', 'ps', 'pus', 'dv', 'div', 'yi', 'yid', 'ug', 'uig', 'ckb', 'syr');

-- Keep the view's locale properties consistent with a fresh installation.
create or replace view enabled_locales as
select * from ad_locales where enabled_p = 't';
