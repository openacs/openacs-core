<?xml version="1.0"?>
<queryset>
  <rdbms><type>postgresql</type><version>7.1</version></rdbms>
  <partialquery name="paginated_user_search">
    <querytext>
$query
limit :fetch_limit offset :page_offset
    </querytext>
  </partialquery>
</queryset>
