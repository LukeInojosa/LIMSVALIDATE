unit TypesHelpersLims;

interface

type
  THelperArrayString = record Helper for TArray<String>
    function Fold(AAppendValue: String): String;
  end;

implementation

function THelperArrayString.Fold(AAppendValue: String): String;
var
  Str: String;
begin
  Result := Default(String);
  for Str in Self do
  begin
    Result := Result + Str + AAppendValue;
  end;

  Delete(Result,Length(Result),1);
end;


end.
