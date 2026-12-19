<master>
  <property name="doc(title)">@page_title;literal@</property>
  <property name="context">@context;literal@</property>

<if @message_count.errors@ not nil>
  <p><strong>Import completed with errors.</strong>
    Some messages may have been imported. See the errors below and the server log for details.
  </p>
  <ul>
    <multiple name="import_errors">
      <li>@import_errors.message@</li>
    </multiple>
  </ul>
</if>
<else>
  <p><adp:icon name="check"> Import complete.</p>
</else>

<p>
  Number of messages processed: @message_count.processed@,
  added: @message_count.added@, updated: @message_count.updated@,
  deleted: @message_count.deleted@.
</p>

<p>
  Catalog directory: <strong>@catalog_dir@</strong>.
</p>

<p>
  <strong>&raquo;</strong> <a href="@return_url@">Return</a>
</p>
