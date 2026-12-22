-- @NAME@: @TITLE@ loader (loads @DATA@.lvl)
print("@NAME@: @TITLE@ loader")
if @VAR@ and @VAR@ ~= "@NAME@" then
	print("@NAME@: @TITLE@ already loaded by " .. @VAR@ .. ", skipping")
elseif ScriptCB_IsFileExist("@DATA@.lvl") == 0 then
	print("@NAME@: @DATA@.lvl is missing, @TITLE@ not loaded")
else
	@VAR@ = "@NAME@"
	ReadDataFile("@DATA@.lvl")
	ScriptCB_DoFile("@SCRIPT@")
end
