unit Lims.Validate.Parser;

interface

uses
  System.Classes,
  System.Generics.Collections,
  GBJSON.Interfaces,
  System.SysUtils,
  System.Rtti,
  System.JSON,
  Lims.Validate.Attributes;

type
  /// <summary>
  ///   Converts a JSON String / TJSONObject (or wraps an existing object) into T
  ///   with an implicit cast, and validates its fields with ValidateFields.
  ///   Free releases the object held in data.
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

  function ValidateProperties(AObject: TObject): TValidateResults;
implementation

uses
  GBJSON.RTTI,
  GBJSON.Serializer;

type
  /// <summary>Collects the errors reported by IValidatable.Validate.</summary>
  TValidationErrors = class(TInterfacedObject, IValidationErrors)
  strict private
    FItems: TList<TValidateResult>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AField, AMessage: String);
    property Items: TList<TValidateResult> read FItems;
  end;

constructor TValidationErrors.Create;
begin
  inherited Create;
  FItems := TList<TValidateResult>.Create;
end;

destructor TValidationErrors.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TValidationErrors.Add(const AField, AMessage: String);
begin
  if AMessage.Trim.IsEmpty then Exit;
  FItems.Add(TValidateResult.Create(AField, AMessage));
end;

/// <summary>
///   Adds one message to the key of AResult. AResult and the key's list
///   are created when needed.
/// </summary>
procedure AddError(var AResult: TValidateResults; const AKey, AMessage: String);
var
  lList: TList<String>;
begin
  if not Assigned(AResult) then
    AResult := TValidateResults.Create([doOwnsValues]);

  if not AResult.TryGetValue(AKey, lList) then
  begin
    lList := TList<String>.Create;
    AResult.Add(AKey, lList);
  end;

  lList.Add(AMessage);
end;

/// <summary>
///   Moves the errors of ANested into AResult, prefixing every key.
///   ANested is freed. AResult is created when needed.
/// </summary>
procedure MergeResults(var AResult: TValidateResults; ANested: TValidateResults;
  const APrefix: String);
var
  lPair: TPair<String, TList<String>>;
begin
  if not Assigned(ANested) then Exit;

  try
    if not Assigned(AResult) then
      AResult := TValidateResults.Create([doOwnsValues]);

    // copy the lists: ANested owns its own and frees them below
    for lPair in ANested do
      AResult.Add(APrefix + '.' + lPair.Key, TList<String>.Create(lPair.Value));
  finally
    ANested.Free;
  end;
end;

function ValidateObject(AObject: TObject; AVisited: TList<TObject>): TValidateResults;
var
  lProp           : TRttiProperty;
  lAttribute      : TCustomAttribute;
  lValidateResult : TValidateResult;
  lValidatable    : IValidatable;
  lErrors         : IValidationErrors;
  lCollector      : TValidationErrors;
  lObjectError    : TValidateResult;
  lObject         : TObject;
  lItems          : TValue;
  I               : Integer;
begin
  Result := nil;

  if not Assigned(AObject) then Exit;

  // guard against circular references (A -> B -> A)
  if AVisited.Contains(AObject) then Exit;
  AVisited.Add(AObject);

  try
    try
      for lProp in TGBRTTI.GetInstance.GetType(AObject.ClassType).GetProperties do
      begin
        // nested objects: validate recursively and prefix the keys with the property name.
        // Attributes declared on the property itself (e.g. a custom "not nil") are evaluated below.
        if lProp.IsObject and lProp.IsReadable then
          MergeResults(Result,
            ValidateObject(lProp.GetValue(AObject).AsObject, AVisited),
            lProp.JSONName);

        // TList<T>, TObjectList<T> and arrays of objects: validate each item as "name[index].key".
        // Collections of simple types have no items to descend into; they are validated
        // by the attributes declared on the collection itself (below).
        lItems := TValue.Empty;

        if lProp.IsList and lProp.IsReadable then
        begin
          lObject := lProp.GetValue(AObject).AsObject;
          if Assigned(lObject) then
            lItems := lObject.InvokeMethod('ToArray', []);
        end
        else if lProp.IsArray and lProp.IsReadable and
          ((lProp.PropertyType is TRttiDynamicArrayType) or
           (lProp.PropertyType is TRttiArrayType)) then
          lItems := lProp.GetValue(AObject);

        if (not lItems.IsEmpty) and lItems.IsArray then
          for I := 0 to Pred(lItems.GetArrayLength) do
          begin
            if not lItems.GetArrayElement(I).IsObject then Break;

            MergeResults(Result,
              ValidateObject(lItems.GetArrayElement(I).AsObject, AVisited),
              Format('%s[%d]', [lProp.JSONName, I]));
          end;

        for lAttribute in lProp.GetAttributes do
        begin
          // search for Validations Custom Attributes
          if not (lAttribute is TCustomAttributeValidation) then continue;

          // if find, validate field and return validation result
          lValidateResult := TCustomAttributeValidation(lAttribute).Check(AObject, lProp);

          // if validate result is empty, then pass
          if(lValidateResult.Key.Trim.IsEmpty or lValidateResult.Value.Trim.IsEmpty)then
            continue;

          AddError(Result, lValidateResult.Key, lValidateResult.Value);
        end;
      end;

      // object-level rules (several fields at once). They run even when attributes failed,
      // so the caller receives every error in a single pass.
      if Supports(AObject, IValidatable, lValidatable) then
      begin
        lCollector := TValidationErrors.Create;
        lErrors    := lCollector;

        lValidatable.Validate(lErrors);

        for lObjectError in lCollector.Items do
          AddError(Result, lObjectError.Key, lObjectError.Value);
      end;
    except
      // never leak a half-built result if a validation raises
      FreeAndNil(Result);
      raise;
    end;
  finally
    AVisited.Remove(AObject);
  end;
end;

function ValidateProperties(AObject: TObject): TValidateResults;
var
  lVisited: TList<TObject>;
begin
  lVisited := TList<TObject>.Create;
  try
    Result := ValidateObject(AObject, lVisited);
  finally
    lVisited.Free;
  end;
end;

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
begin
  Result := ValidateProperties(Self.data);
end;

class operator Parser<T>.Implicit(AValue: T): Parser<T>;
begin
  Result.data := AValue;
end;

end.
