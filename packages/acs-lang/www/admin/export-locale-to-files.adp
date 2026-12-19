<master>
 <property name="doc(title)">@page_title;literal@</property>
 <property name="context">@context;literal@</property>

<p>
  Export finished.
</p>

<if @skipped_packages@ not nil>
  <p role="note">#acs-lang.Catalog_export_skipped#</p>
</if>

<ul class="action-links">
  <li><a href="@return_url@">Return to the locale page</a></li>
</ul>
