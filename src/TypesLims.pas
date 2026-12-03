unit TypesLims;

interface

uses
  System.Classes,
  System.Generics.Collections,
  GBJSON.Interfaces,
  System.SysUtils,
  System.Rtti,
  System.JSON,
  TypesAttributesLims;

type
  /// <summary>
  ///   Permite fazer um cast de String para TJSONObject
  ///   de forma implicita e validar fields
  /// </summary>
  Parser<T: class, constructor> = record
  strict private
    Fdata: T;
  public
    property data: T read Fdata write Fdata;
    function ValidateFields: TValidateResults;

    class operator Implicit(AValue: T): Parser<T>; overload;
    class operator Implicit(AValue: String): Parser<T>; overload;
    class operator Implicit(AValue: TJSONObject): Parser<T>; overload;
    procedure Free;
  end;

implementation

uses
  GBJSON.RTTI,
  GBJSON.Serializer;

{ Parser<T> }

procedure Parser<T>.Free;
begin
  if Assigned(data) then
    data.Free;
  data := nil;
end;

class operator Parser<T>.Implicit(AValue: String): Parser<T>;
var
  lSerializer: IGBJSONSerializer<T>;
begin
  lSerializer := TGBJSONSerializer<T>.New(False);
  Result.data := lSerializer.JsonStringToObject(AValue);
end;


class operator Parser<T>.Implicit(AValue: TJSONObject): Parser<T>;
var
  lSerializer: IGBJSONSerializer<T>;
begin
  lSerializer := TGBJSONSerializer<T>.New(False);
  Result.data := lSerializer.JsonObjectToObject(AValue);
end;

function Parser<T>.ValidateFields: TValidateResults;
var
  lProp: TRttiProperty;
  lAttribute: TCustomAttribute;
  lValidateResult : TValidateResult;
  lItem: TList<String>;
begin
  Result := TValidateResults.Create([doOwnsValues]);

  if not Assigned(Self.data) then
  begin
    lItem := TList<String>.Create;
    lItem.Add('data is empty');

    Result.Add('#', lItem);
    Exit;
  end;

  for lProp in TGBRTTI.GetInstance.GetType(Self.data.ClassType).GetProperties do
  begin
    for lAttribute in lProp.GetAttributes do
    begin
      // search for Validations Custom Attributes
      if not (lAttribute is TCustomAttributeValidation) then continue;

      // if find, validate field and return validation result
      lValidateResult := TCustomAttributeValidation(lAttribute).Check(Self.data, lProp);

      // if validate result is empty, then pass
      if(lValidateResult.Key.Trim.IsEmpty or lValidateResult.Value.Trim.IsEmpty)then
        continue;

      // if validate result is not empty
      lItem := nil;

      // verify if validate result is register to the property name
      if Result.TryGetValue(lValidateResult.Key,lItem) then
      begin
        // if so , insert new validation observation in
        lItem.Add(lValidateResult.Value);
        continue;
      end;

      // else , create new validation result
      lItem := TList<String>.Create;
      lItem.Add(lValidateResult.Value);

      Result.Add(
        lValidateResult.Key,
        lItem);
    end;
  end;
end;

class operator Parser<T>.Implicit(AValue: T): Parser<T>;
begin
  Result.data := AValue;
end;

end.
