<?xml version="1.0"?>
<queryset>
  <rdbms><type>oracle</type><version>8.1.6</version></rdbms>
  <partialquery name="paginated_user_search">
    <querytext>
select * from (
    select user_page.*, rownum as search_rownum from (
        $query
    ) user_page where rownum between 1 and :fetch_end
) where search_rownum > :page_offset
    </querytext>
  </partialquery>
</queryset>
