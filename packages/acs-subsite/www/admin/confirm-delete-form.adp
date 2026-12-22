<form method="post" action="@action@">
<input type="hidden" name="__csrf_token" value="@::__csrf_token@">
@export_vars;noquote@

<div>
    <input type="submit" name="operation" value="@no_button@">
    <input type="submit" name="operation" value="@yes_button@">
</div>

</form>
