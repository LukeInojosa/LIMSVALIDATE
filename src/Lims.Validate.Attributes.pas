unit Lims.Validate.Attributes;

interface

uses
  System.Rtti, System.Generics.Collections, System.Classes;

type
  TValidateResults = TObjectDictionary<String,TList<String>>;
  TValidateResult  = TPair<string, string>;

  /// <summary>
  ///   Base class of every validation attribute. To create your own validator,
  ///   inherit from it and override only the Check overloads for the types you
  ///   want to validate (String, Integer, Int64, Extended). Arrays and lists
  ///   are validated item by item by the base class.
  ///   Return Default(TValidateResult) when the value is valid.
  /// </summary>
  TCustomAttributeValidation = class(TCustomAttribute)
  strict protected
    /// <summary>
    ///   Adds the error of one array item (if any) to the array's result,
    ///   as "[index] message", joining several errors with "; "
    /// </summary>
    procedure Accumulate(var AResult: TValidateResult; const AFieldName: String;
      AIndex: Integer; const AItem: TValidateResult);
  public
    function Check(AObject: TObject; AValue: TRttiProperty) : TValidateResult; overload;
    function Check(AFieldName:String; AArrayValue: TValue; ATypeInfo: TRttiType): TValidateResult; overload;

    function Check(AFieldName:String; AValue: String)       : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: Integer)      : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: Int64)        : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: Extended)     : TValidateResult; overload; virtual;

    function Check(AFieldName:String; AValue: TArray<String>)     : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: TArray<Integer>)     : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: TArray<Int64>)     : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: TArray<Extended>)     : TValidateResult; overload; virtual;
  end;

  /// <summary>String must not be blank; array/list must have items.</summary>
  NotEmpty = class(TCustomAttributeValidation)
    function Check(AFieldName:String; AValue:String): TValidateResult; overload; override;
    // on arrays: the array itself must have items (and each item is checked too)
    function Check(AFieldName:String; AValue: TArray<String>)   : TValidateResult; overload; override;
    function Check(AFieldName:String; AValue: TArray<Integer>)  : TValidateResult; overload; override;
    function Check(AFieldName:String; AValue: TArray<Int64>)    : TValidateResult; overload; override;
    function Check(AFieldName:String; AValue: TArray<Extended>) : TValidateResult; overload; override;
  end;

  /// <summary>
  ///   Number must be inside [Min, Max]. On strings, the string LENGTH
  ///   must be inside [Min, Max] (see also StringLength).
  /// </summary>
  Between = class(TCustomAttributeValidation)
  private
    MinInt64: Int64;
    MaxInt64: Int64;
    MinExtended: Extended;
    MaxExtended: Extended;
  public
    function Check(AFieldName: String; AValue: Integer): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Int64): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Extended): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
    constructor Create(AMin: Extended; AMax: Extended); overload;
    constructor Create(AMin: Int64; AMax: Int64); overload;
  end;

  /// <summary>Number must be greater than or equal to the limit.</summary>
  Min = class(TCustomAttributeValidation)
  private
    FLimitInt64: Int64;
    FLimitExtended: Extended;
  public
    function Check(AFieldName: String; AValue: Integer): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Int64): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Extended): TValidateResult; overload; override;
    constructor Create(ALimit: Extended); overload;
    constructor Create(ALimit: Int64); overload;
  end;

  /// <summary>Number must be less than or equal to the limit.</summary>
  Max = class(TCustomAttributeValidation)
  private
    FLimitInt64: Int64;
    FLimitExtended: Extended;
  public
    function Check(AFieldName: String; AValue: Integer): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Int64): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Extended): TValidateResult; overload; override;
    constructor Create(ALimit: Extended); overload;
    constructor Create(ALimit: Int64); overload;
  end;

  /// <summary>
  ///   String length must be inside [Min, Max].
  ///   (Named StringLength, not Length, to not hide System.Length.)
  /// </summary>
  StringLength = class(TCustomAttributeValidation)
  private
    FMin: Integer;
    FMax: Integer;
  public
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
    constructor Create(AMin: Integer; AMax: Integer);
  end;

  /// <summary>String length must be at most the limit.</summary>
  MaxLength = class(TCustomAttributeValidation)
  private
    FMax: Integer;
  public
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
    constructor Create(AMax: Integer);
  end;

  /// <summary>
  ///   String must match the regular expression (it is NOT anchored: use ^ and $
  ///   to match the whole value). Empty strings are accepted; combine with
  ///   NotEmpty to require a value.
  /// </summary>
  Regex = class(TCustomAttributeValidation)
  private
    FPattern: String;
    FMessage: String;
  public
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
    constructor Create(APattern: String; AMessage: String = '');
  end;

  /// <summary>
  ///   String must look like an e-mail address. Empty strings are accepted;
  ///   combine with NotEmpty to require a value.
  /// </summary>
  Email = class(TCustomAttributeValidation)
  public
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
  end;

  /// <summary>
  ///   Value must be one of the listed ones. Items are trimmed.
  ///   Works on strings and integers. Case-insensitive unless ACaseSensitive.
  /// </summary>
  MustBeIn = class(TCustomAttributeValidation)
  private
    FPossibleValues: TArray<String>;
    FCaseSensitive: Boolean;
    function Contains(const AValue: String): Boolean;
  public
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Integer): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Int64): TValidateResult; overload; override;
    constructor Create(APossibleValues: String; ASeparator: String = ',';
      ACaseSensitive: Boolean = False);
  end;


implementation uses
  GBJSON.RTTI, System.SysUtils, System.RegularExpressions;

const
  EMAIL_PATTERN = '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$';

{ TCustomAttributeValidation }

function TCustomAttributeValidation.Check(AObject: TObject;
  AValue: TRttiProperty): TValidateResult;
var
  lList: TObject;
  lName: String;
begin
  Result := Default(TValidateResult);

  if not AValue.IsReadable then Exit;

  // the error key is the name the property has in the JSON (JSONProp, naming case...)
  lName := AValue.JSONName;

  if AValue.IsArray then
  begin
    // dynamic and static arrays are validated; sets are ignored
    if AValue.PropertyType is TRttiDynamicArrayType then
      Result := Self.Check(lName, AValue.GetValue(AObject),
        TRttiDynamicArrayType(AValue.PropertyType).ElementType)
    else if AValue.PropertyType is TRttiArrayType then
      Result := Self.Check(lName, AValue.GetValue(AObject),
        TRttiArrayType(AValue.PropertyType).ElementType);
  end
  else if AValue.IsList then
  begin
    // TList<T> / TObjectList<T>: validated like an array (GBJSON's own ToArray approach).
    // A nil list is not validated.
    lList := AValue.GetValue(AObject).AsObject;
    if Assigned(lList) then
      Result := Self.Check(lName, lList.InvokeMethod('ToArray', []),
        AValue.GetListType(AObject));
  end
  else if AValue.IsString then
    Result := Self.Check(lName, AValue.GetValue(AObject).AsString)
  else if AValue.IsInteger then
    Result := Self.Check(lName, AValue.GetValue(AObject).AsInteger)
  else if AValue.IsInt64 then
    Result := Self.Check(lName, AValue.GetValue(AObject).AsInt64)
  else if AValue.IsFloat then
    Result := Self.Check(lName, AValue.GetValue(AObject).AsExtended)
  else if AValue.IsEnum or AValue.IsBoolean or AValue.IsDateTime then
    Exit // enums, booleans and dates are not validated
  else
    raise Exception.CreateFmt(
      'Validation attributes are not supported on property "%s" (type %s)',
      [AValue.Name, AValue.PropertyType.ToString]);
end;

function TCustomAttributeValidation.Check(AFieldName:String; AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName:String; AValue: Integer): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName:String; AValue: Int64): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName:String; AValue: Extended): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AArrayValue: TValue; ATypeInfo: TRttiType): TValidateResult;
var
  I              : Integer;
  lArrayString   : TArray<String>;
  lArrayInt64    : TArray<Int64>;
  lArrayExtended : TArray<Extended>;
  lArrayInteger  : TArray<Integer>;
  lLength        : Integer;
begin
  Result := Default(TValidateResult);

  // unknown element type: nothing to validate
  if not Assigned(ATypeInfo) then Exit;

  // a nil dynamic array comes as an empty TValue: validate it as a zero-length array
  if AArrayValue.IsEmpty then
    lLength := 0
  else
    lLength := AArrayValue.GetArrayLength;

  if ATypeInfo.TypeKind.IsString then
  begin
    SetLength(lArrayString,lLength);
    for I := 0 to (lLength-1) do
      lArrayString[I] := AArrayValue.GetArrayElement(I).AsString;

    Result := Self.Check(AFieldName, lArrayString);
  end
  else if ATypeInfo.TypeKind.IsInteger then
  begin
    SetLength(lArrayInteger,lLength);
    for I := 0 to (lLength-1) do
      lArrayInteger[I] := AArrayValue.GetArrayElement(I).AsInteger;

    Result := Self.Check(AFieldName, lArrayInteger);
  end
  else if ATypeInfo.TypeKind.IsInt64 then
  begin
    SetLength(lArrayInt64,lLength);
    for I := 0 to (lLength-1) do
      lArrayInt64[I] := AArrayValue.GetArrayElement(I).AsInt64;

    Result := Self.Check(AFieldName, lArrayInt64);
  end
  else if ATypeInfo.TypeKind.IsFloat then
  begin
    SetLength(lArrayExtended,lLength);
    for I := 0 to (lLength-1) do
      lArrayExtended[I] := AArrayValue.GetArrayElement(I).AsExtended;

    Result := Self.Check(AFieldName, lArrayExtended);
  end;
  // other element types (enums included) are not validated
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<String>): TValidateResult;
var
  I: Integer;
begin
  Result := Default(TValidateResult);
  for I := 0 to High(AValue) do
    Self.Accumulate(Result, AFieldName, I, Self.Check(AFieldName, AValue[I]));
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<Integer>): TValidateResult;
var
  I: Integer;
begin
  Result := Default(TValidateResult);
  for I := 0 to High(AValue) do
    Self.Accumulate(Result, AFieldName, I, Self.Check(AFieldName, AValue[I]));
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<Int64>): TValidateResult;
var
  I: Integer;
begin
  Result := Default(TValidateResult);
  for I := 0 to High(AValue) do
    Self.Accumulate(Result, AFieldName, I, Self.Check(AFieldName, AValue[I]));
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<Extended>): TValidateResult;
var
  I: Integer;
begin
  Result := Default(TValidateResult);
  for I := 0 to High(AValue) do
    Self.Accumulate(Result, AFieldName, I, Self.Check(AFieldName, AValue[I]));
end;

procedure TCustomAttributeValidation.Accumulate(var AResult: TValidateResult;
  const AFieldName: String; AIndex: Integer; const AItem: TValidateResult);
var
  lMessage: String;
begin
  if AItem.Key.Trim.IsEmpty or AItem.Value.Trim.IsEmpty then Exit;

  lMessage := Format('[%d] %s', [AIndex, AItem.Value]);

  if AResult.Value.IsEmpty then
    AResult := TValidateResult.Create(AFieldName, lMessage)
  else
    AResult := TValidateResult.Create(AFieldName, AResult.Value + '; ' + lMessage);
end;

{ NotEmpty }

function NotEmpty.Check(AFieldName:String; AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);
  if AValue.Trim.IsEmpty then
    Result := TValidateResult.Create(AFieldName,'value cannot be empty');
end;

function NotEmpty.Check(AFieldName: String; AValue: TArray<String>): TValidateResult;
begin
  if Length(AValue) = 0 then
    Result := TValidateResult.Create(AFieldName, 'array cannot be empty')
  else
    Result := inherited Check(AFieldName, AValue);
end;

function NotEmpty.Check(AFieldName: String; AValue: TArray<Integer>): TValidateResult;
begin
  if Length(AValue) = 0 then
    Result := TValidateResult.Create(AFieldName, 'array cannot be empty')
  else
    Result := inherited Check(AFieldName, AValue);
end;

function NotEmpty.Check(AFieldName: String; AValue: TArray<Int64>): TValidateResult;
begin
  if Length(AValue) = 0 then
    Result := TValidateResult.Create(AFieldName, 'array cannot be empty')
  else
    Result := inherited Check(AFieldName, AValue);
end;

function NotEmpty.Check(AFieldName: String; AValue: TArray<Extended>): TValidateResult;
begin
  if Length(AValue) = 0 then
    Result := TValidateResult.Create(AFieldName, 'array cannot be empty')
  else
    Result := inherited Check(AFieldName, AValue);
end;

{ Between }

function Between.Check(AFieldName: String; AValue: Int64): TValidateResult;
begin
  Result := Default(TValidateResult);

  if((AValue < Self.MinInt64) or (AValue > Self.MaxInt64))then
    Result := TValidateResult.Create( AFieldName,
      Format('value must be between %d e %d', [Self.MinInt64, Self.MaxInt64]));
end;

function Between.Check(AFieldName, AValue: String): TValidateResult;
begin
  inherited;
  if((AValue.Length < Self.MinInt64) or (AValue.Length > Self.MaxInt64))then
    Result := TValidateResult.Create(
      AFieldName,
      Format('value must be between %d e %d', [Self.MinInt64, Self.MaxInt64]));
end;


function Between.Check(AFieldName: String; AValue: Integer): TValidateResult;
begin
  inherited;
  if((AValue < Self.MinInt64) or (AValue > Self.MaxInt64))then
    Result := TValidateResult.Create( AFieldName,
      Format('value must be between %d e %d', [Self.MinInt64, Self.MaxInt64]));
end;

constructor Between.Create(AMin, AMax: Extended);
begin
  Self.MinExtended := AMin;
  Self.MaxExtended := AMax;

  // Integer limits are the tightest integers inside [AMin, AMax]:
  // ceil(AMin) and floor(AMax). This way integer values and string
  // lengths are validated against the same range.
  Self.MinInt64 := Trunc(AMin);
  if Self.MinInt64 < AMin then
    Inc(Self.MinInt64);

  Self.MaxInt64 := Trunc(AMax);
  if Self.MaxInt64 > AMax then
    Dec(Self.MaxInt64);
end;

constructor Between.Create(AMin, AMax: Int64);
begin
  Self.MinInt64 := AMin;
  Self.MaxInt64 := AMax;

  // Keep the float limits in sync, so a float property
  // is validated against the same range.
  Self.MinExtended := AMin;
  Self.MaxExtended := AMax;
end;


function Between.Check(AFieldName: String; AValue: Extended): TValidateResult;
begin
  inherited;
  if((AValue < Self.MinExtended) or (AValue > Self.MaxExtended))then
    Result := TValidateResult.Create(
      AFieldName,
      Format('value must be between %g e %g', [Self.MinExtended, Self.MaxExtended]));
end;

{ Min }

constructor Min.Create(ALimit: Extended);
begin
  FLimitExtended := ALimit;

  // ceil(ALimit): the smallest integer that satisfies the limit
  FLimitInt64 := Trunc(ALimit);
  if FLimitInt64 < ALimit then
    Inc(FLimitInt64);
end;

constructor Min.Create(ALimit: Int64);
begin
  FLimitInt64    := ALimit;
  FLimitExtended := ALimit;
end;

function Min.Check(AFieldName: String; AValue: Integer): TValidateResult;
begin
  Result := Self.Check(AFieldName, Int64(AValue));
end;

function Min.Check(AFieldName: String; AValue: Int64): TValidateResult;
begin
  Result := Default(TValidateResult);
  if AValue < FLimitInt64 then
    Result := TValidateResult.Create(AFieldName,
      Format('value must be at least %d', [FLimitInt64]));
end;

function Min.Check(AFieldName: String; AValue: Extended): TValidateResult;
begin
  Result := Default(TValidateResult);
  if AValue < FLimitExtended then
    Result := TValidateResult.Create(AFieldName,
      Format('value must be at least %g', [FLimitExtended]));
end;

{ Max }

constructor Max.Create(ALimit: Extended);
begin
  FLimitExtended := ALimit;

  // floor(ALimit): the largest integer that satisfies the limit
  FLimitInt64 := Trunc(ALimit);
  if FLimitInt64 > ALimit then
    Dec(FLimitInt64);
end;

constructor Max.Create(ALimit: Int64);
begin
  FLimitInt64    := ALimit;
  FLimitExtended := ALimit;
end;

function Max.Check(AFieldName: String; AValue: Integer): TValidateResult;
begin
  Result := Self.Check(AFieldName, Int64(AValue));
end;

function Max.Check(AFieldName: String; AValue: Int64): TValidateResult;
begin
  Result := Default(TValidateResult);
  if AValue > FLimitInt64 then
    Result := TValidateResult.Create(AFieldName,
      Format('value must be at most %d', [FLimitInt64]));
end;

function Max.Check(AFieldName: String; AValue: Extended): TValidateResult;
begin
  Result := Default(TValidateResult);
  if AValue > FLimitExtended then
    Result := TValidateResult.Create(AFieldName,
      Format('value must be at most %g', [FLimitExtended]));
end;

{ StringLength }

constructor StringLength.Create(AMin, AMax: Integer);
begin
  FMin := AMin;
  FMax := AMax;
end;

function StringLength.Check(AFieldName, AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);
  if (AValue.Length < FMin) or (AValue.Length > FMax) then
    Result := TValidateResult.Create(AFieldName,
      Format('length must be between %d and %d', [FMin, FMax]));
end;

{ MaxLength }

constructor MaxLength.Create(AMax: Integer);
begin
  FMax := AMax;
end;

function MaxLength.Check(AFieldName, AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);
  if AValue.Length > FMax then
    Result := TValidateResult.Create(AFieldName,
      Format('length must be at most %d', [FMax]));
end;

{ Regex }

constructor Regex.Create(APattern, AMessage: String);
begin
  FPattern := APattern;
  FMessage := AMessage;
end;

function Regex.Check(AFieldName, AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, FPattern) then
  begin
    if FMessage.IsEmpty then
      Result := TValidateResult.Create(AFieldName, 'value does not match the expected format')
    else
      Result := TValidateResult.Create(AFieldName, FMessage);
  end;
end;

{ Email }

function Email.Check(AFieldName, AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, EMAIL_PATTERN) then
    Result := TValidateResult.Create(AFieldName, 'value must be a valid e-mail');
end;

{ MustBeIn }

constructor MustBeIn.Create(APossibleValues: String; ASeparator: String;
  ACaseSensitive: Boolean);
var
  I: Integer;
begin
  FCaseSensitive  := ACaseSensitive;
  FPossibleValues := APossibleValues.Split([ASeparator]);

  for I := 0 to High(FPossibleValues) do
    FPossibleValues[I] := FPossibleValues[I].Trim;
end;

function MustBeIn.Contains(const AValue: String): Boolean;
var
  lValue: String;
begin
  Result := True;

  for lValue in FPossibleValues do
    if (FCaseSensitive and (lValue = AValue)) or
       ((not FCaseSensitive) and SameText(lValue, AValue)) then
      Exit;

  Result := False;
end;

function MustBeIn.Check(AFieldName: String; AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);

  if not Self.Contains(AValue) then
    Result := TValidateResult.Create(
      AFieldName,
      Format('Value must be in [%s]', [string.Join(',', FPossibleValues)])
    );
end;

function MustBeIn.Check(AFieldName: String; AValue: Integer): TValidateResult;
begin
  Result := Self.Check(AFieldName, IntToStr(AValue));
end;

function MustBeIn.Check(AFieldName: String; AValue: Int64): TValidateResult;
begin
  Result := Self.Check(AFieldName, IntToStr(AValue));
end;

end.
