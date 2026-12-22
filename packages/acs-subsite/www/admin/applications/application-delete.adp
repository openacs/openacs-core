<master>
  <property name="doc(title)">@page_title;literal@</property>
  <property name="context">@context;literal@</property>

<h2>@page_title@</h2>
@listing;noquote@

<p>
  Are you sure you want to delete <if @num;literal@ true>this application</if><else>these @num@ applications</else>?
</p>

<p>
  <include src="/packages/acs-subsite/lib/admin-post-action" url="@yes_url;literal@" label="Delete" presentation="button">
  &nbsp;&nbsp;&nbsp;&nbsp;
  <a href="@no_url@" class="button">Cancel, do not delete</a>
</p>
