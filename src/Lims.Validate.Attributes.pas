unit Lims.Validate.Attributes;

interface

uses
  System.Rtti, System.Generics.Collections, System.Classes, System.SysUtils;

type
  TValidateResults = TObjectDictionary<String,TList<String>>;
  TValidateResult  = TPair<string, string>;

  /// <summary>
  ///   Collects the errors of an object-level rule (see IValidatable).
  /// </summary>
  IValidationErrors = interface
    ['{61DF4361-B15D-499D-920A-37910A6630F2}']
    /// <summary>
    ///   Registers an error. AField is the key used in the result (use the JSON
    ///   name of the property); it is prefixed when the object is nested.
    ///   Empty messages are ignored. Several errors can share the same field.
    /// </summary>
    procedure Add(const AField, AMessage: String);
  end;

  /// <summary>
  ///   Optional interface for classes that have rules involving more than one
  ///   field ("password = confirmation", "end after start"...). It is called after
  ///   the attributes of the object were checked, even when some of them failed.
  ///   Implement it on a class that does not use reference counting (for example
  ///   deriving from TSingletonImplementation, in System.Generics.Defaults),
  ///   otherwise the object may be destroyed when the validation releases the
  ///   interface.
  /// </summary>
  IValidatable = interface
    ['{C057271B-8D87-4FC8-B016-A55682523C04}']
    procedure Validate(const AErrors: IValidationErrors);
  end;

  /// <summary>
  ///   Raise it from a Validate* method to report invalid data: the framework
  ///   catches it and uses its message as the error of the field (or of the item).
  ///   Any other exception is NOT caught: it is a bug or a wrong use of the
  ///   attribute and propagates to the caller.
  ///   Returning the message is the preferred way; raising is handy when the
  ///   validator calls code that already raises on invalid data (a parser...).
  /// </summary>
  EValidationError = class(Exception);

  /// <summary>
  ///   Base class of every validation attribute.
  ///
  ///   TO CREATE YOUR OWN VALIDATOR: inherit from it and override only the
  ///   methods of the types you want to validate. Each one receives the value
  ///   and returns the error message, or '' when the value is valid:
  ///
  ///     ValidateString    - string
  ///     ValidateInteger   - Integer, Int64, Byte, Word... (always as Int64)
  ///     ValidateFloat     - Double, Single, Extended, Currency
  ///     ValidateBoolean   - Boolean
  ///     ValidateDateTime  - TDateTime, TDate, TTime
  ///     ValidateValue     - anything else (enum, set, object, record...)
  ///     ValidateCount     - number of items of an array or list
  ///
  ///   Instead of returning the message you may raise EValidationError.
  ///   The user may replace the message of any attribute through the optional
  ///   AMessage constructor parameter (the framework substitutes it).
  ///   Types you do not override are always valid. Arrays and lists are
  ///   validated item by item: each item goes through the method of its type.
  ///   The field name is attached by the framework.
  ///
  ///   Validators are shared instances: keep them stateless after the constructor.
  ///   They can be tested directly: MyValidator.Create(...).ValidateString('x').
  /// </summary>
  TCustomAttributeValidation = class(TCustomAttribute)
  strict private
    FMessage: String;
    /// <summary>Replaces a non-empty error by the custom message, when there is one</summary>
    function Customize(const AError: String): String;
    /// <summary>Sends one value to the method of its type</summary>
    function ValidateByKind(const AValue: TValue): String;
    /// <summary>Same, turning an EValidationError into the error message</summary>
    function ValidateByType(const AValue: TValue): String;
    /// <summary>Validates the count and every item of an array or list</summary>
    function ValidateItems(const AFieldName: String; const AItems: TValue): TValidateResult;
  public
    /// <summary>
    ///   AMessage (optional) replaces the default error message of the attribute:
    ///   [NotEmpty('name is required')]. Every attribute accepts it as its last
    ///   parameter; a custom validator without its own constructor gets it for free
    ///   (one with its own constructor can call inherited Create(AMessage)).
    ///   The framework applies it to every error of the attribute (the array rule
    ///   and each item included); calling a Validate* method directly returns the
    ///   original message.
    /// </summary>
    constructor Create(const AMessage: String = '');

    /// <summary>Used by the framework: validates a property of AObject.</summary>
    function Check(AObject: TObject; AValue: TRttiProperty): TValidateResult;

    function ValidateString(const AValue: String): String; virtual;
    function ValidateInteger(const AValue: Int64): String; virtual;
    function ValidateFloat(const AValue: Extended): String; virtual;
    function ValidateBoolean(const AValue: Boolean): String; virtual;
    function ValidateDateTime(const AValue: TDateTime): String; virtual;
    /// <summary>
    ///   Called for every type that has no method of its own: enums, sets,
    ///   objects (nil included), records... By default enums, sets and objects are
    ///   accepted and any other type raises (the attribute cannot be used on it).
    ///   Boolean and TDateTime also end up here unless you override their methods.
    /// </summary>
    function ValidateValue(const AValue: TValue): String; virtual;
    /// <summary>
    ///   Rule for the whole array/list (called with the number of items), before
    ///   its items are checked. Use it for "at least / at most N items".
    /// </summary>
    function ValidateCount(const ACount: Integer): String; virtual;
  end;

  /// <summary>String must not be blank; array/list must have items.</summary>
  NotEmpty = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
    function ValidateCount(const ACount: Integer): String; override;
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
    function ValidateInteger(const AValue: Int64): String; override;
    function ValidateFloat(const AValue: Extended): String; override;
    function ValidateString(const AValue: String): String; override;
    constructor Create(AMin: Extended; AMax: Extended; const AMessage: String = ''); overload;
    constructor Create(AMin: Int64; AMax: Int64; const AMessage: String = ''); overload;
  end;

  /// <summary>
  ///   Number must be greater than or equal to the limit.
  ///   (The class is MinAttribute, so [Min(x)] does not collide with System.Math.Min.)
  /// </summary>
  MinAttribute = class(TCustomAttributeValidation)
  private
    FLimitInt64: Int64;
    FLimitExtended: Extended;
  public
    function ValidateInteger(const AValue: Int64): String; override;
    function ValidateFloat(const AValue: Extended): String; override;
    constructor Create(ALimit: Extended; const AMessage: String = ''); overload;
    constructor Create(ALimit: Int64; const AMessage: String = ''); overload;
  end;

  /// <summary>
  ///   Number must be less than or equal to the limit.
  ///   (The class is MaxAttribute, so [Max(x)] does not collide with System.Math.Max.)
  /// </summary>
  MaxAttribute = class(TCustomAttributeValidation)
  private
    FLimitInt64: Int64;
    FLimitExtended: Extended;
  public
    function ValidateInteger(const AValue: Int64): String; override;
    function ValidateFloat(const AValue: Extended): String; override;
    constructor Create(ALimit: Extended; const AMessage: String = ''); overload;
    constructor Create(ALimit: Int64; const AMessage: String = ''); overload;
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
    function ValidateString(const AValue: String): String; override;
    constructor Create(AMin: Integer; AMax: Integer; const AMessage: String = '');
  end;

  /// <summary>String length must be at most the limit.</summary>
  MaxLength = class(TCustomAttributeValidation)
  private
    FMax: Integer;
  public
    function ValidateString(const AValue: String): String; override;
    constructor Create(AMax: Integer; const AMessage: String = '');
  end;

  /// <summary>
  ///   String must match the regular expression (it is NOT anchored: use ^ and $
  ///   to match the whole value). Empty strings are accepted; combine with
  ///   NotEmpty to require a value.
  /// </summary>
  Regex = class(TCustomAttributeValidation)
  private
    FPattern: String;
  public
    function ValidateString(const AValue: String): String; override;
    constructor Create(const APattern: String; const AMessage: String = '');
  end;

  /// <summary>
  ///   String must look like an e-mail address. Empty strings are accepted;
  ///   combine with NotEmpty to require a value.
  /// </summary>
  Email = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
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
    function ValidateString(const AValue: String): String; override;
    function ValidateInteger(const AValue: Int64): String; override;
    constructor Create(APossibleValues: String; ASeparator: String = ',';
      ACaseSensitive: Boolean = False; const AMessage: String = '');
  end;

  /// <summary>String length must be at least the limit.</summary>
  MinLength = class(TCustomAttributeValidation)
  private
    FMin: Integer;
  public
    function ValidateString(const AValue: String): String; override;
    constructor Create(AMin: Integer; const AMessage: String = '');
  end;

  /// <summary>Number must be greater than zero (use Min(0) to also accept zero).</summary>
  Positive = class(TCustomAttributeValidation)
  public
    function ValidateInteger(const AValue: Int64): String; override;
    function ValidateFloat(const AValue: Extended): String; override;
  end;

  /// <summary>Array/list must have at least N items.</summary>
  MinItems = class(TCustomAttributeValidation)
  private
    FMin: Integer;
  public
    function ValidateCount(const ACount: Integer): String; override;
    constructor Create(AMin: Integer; const AMessage: String = '');
  end;

  /// <summary>Array/list must have between Min and Max items.</summary>
  ItemCount = class(TCustomAttributeValidation)
  private
    FMin: Integer;
    FMax: Integer;
  public
    function ValidateCount(const ACount: Integer): String; override;
    constructor Create(AMin: Integer; AMax: Integer; const AMessage: String = '');
  end;

  /// <summary>
  ///   Object/nested property is required: it cannot be nil. (A string is checked by
  ///   NotEmpty.) Other types are accepted.
  /// </summary>
  Required = class(TCustomAttributeValidation)
  public
    function ValidateValue(const AValue: TValue): String; override;
  end;

  /// <summary>Boolean must be True (e.g. acceptance of the terms).</summary>
  AssertTrue = class(TCustomAttributeValidation)
  public
    function ValidateBoolean(const AValue: Boolean): String; override;
  end;

  /// <summary>Date/time must be in the past.</summary>
  Past = class(TCustomAttributeValidation)
  public
    function ValidateDateTime(const AValue: TDateTime): String; override;
  end;

  /// <summary>Date/time must be in the future.</summary>
  Future = class(TCustomAttributeValidation)
  public
    function ValidateDateTime(const AValue: TDateTime): String; override;
  end;

  /// <summary>
  ///   String must be an absolute http or https URL. Empty strings are accepted;
  ///   combine with NotEmpty to require a value.
  /// </summary>
  Url = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>
  ///   String must be a UUID/GUID in the 8-4-4-4-12 hexadecimal format (no braces).
  ///   Empty strings are accepted.
  /// </summary>
  Uuid = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>String must be an IPv4 address (a.b.c.d). Empty strings are accepted.</summary>
  IPv4 = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>String must have only digits (0-9). Empty strings are accepted.</summary>
  Numeric = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>
  ///   String must have only letters and digits (A-Z, a-z, 0-9). Empty strings are accepted.
  /// </summary>
  Alphanumeric = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>
  ///   String must be a valid Brazilian CPF, with or without mask (123.456.789-09).
  ///   Empty strings are accepted.
  /// </summary>
  Cpf = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>
  ///   String must be a valid Brazilian CNPJ, with or without mask (12.345.678/0001-95).
  ///   Supports the alphanumeric CNPJ (letters in the first 12 positions).
  ///   Empty strings are accepted.
  /// </summary>
  Cnpj = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

implementation uses
  GBJSON.RTTI, System.TypInfo, System.RegularExpressions;

const
  EMAIL_PATTERN = '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$';

  URL_PATTERN  = '^https?://[^\s/$.?#][^\s]*$';
  UUID_PATTERN = '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$';
  IPV4_PATTERN = '^((25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])\.){3}(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])$';

function ToResult(const AFieldName, AMessage: String): TValidateResult;
begin
  if AMessage.Trim.IsEmpty then
    Result := Default(TValidateResult)
  else
    Result := TValidateResult.Create(AFieldName, AMessage);
end;

/// <summary>The message of an EValidationError ('invalid value' if it has none)</summary>
function ErrorMessage(E: Exception): String;
begin
  Result := E.Message;
  if Result.Trim.IsEmpty then
    Result := 'invalid value';
end;

/// <summary>Removes the mask characters of CPF/CNPJ (. - /)</summary>
function StripMask(const AValue: String): String;
begin
  Result := AValue.Replace('.', '').Replace('-', '').Replace('/', '');
end;

function AllCharsEqual(const AValue: String): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 1 to Pred(AValue.Length) do
    if AValue.Chars[I] <> AValue.Chars[0] then
      Exit(False);
end;

/// <summary>
///   Mod 11 check digit of the first ACount chars of AValue (digits or A-Z, value = ord - 48).
///   ACnpj selects the CNPJ weights (5,4,3,2,9,8...) instead of the CPF ones (10,9,8...).
/// </summary>
function CheckDigit(const AValue: String; ACount: Integer; ACnpj: Boolean): Integer;
var
  I, lWeight, lSum: Integer;
begin
  lSum := 0;
  for I := 0 to Pred(ACount) do
  begin
    if ACnpj then
      lWeight := ((ACount - 1 - I) mod 8) + 2   // 5,4,3,2,9,8,7... / 6,5,4,3,2,9...
    else
      lWeight := ACount + 1 - I;                // 10..2 / 11..2

    lSum := lSum + (Ord(AValue.Chars[I]) - 48) * lWeight;
  end;

  Result := lSum mod 11;
  if Result < 2 then
    Result := 0
  else
    Result := 11 - Result;
end;

function IsDateTimeType(AInfo: PTypeInfo): Boolean;
begin
  Result := (AInfo = TypeInfo(TDateTime)) or (AInfo = TypeInfo(TDate)) or
    (AInfo = TypeInfo(TTime));
end;

{ TCustomAttributeValidation }

constructor TCustomAttributeValidation.Create(const AMessage: String);
begin
  inherited Create;
  FMessage := AMessage;
end;

function TCustomAttributeValidation.Customize(const AError: String): String;
begin
  if AError.Trim.IsEmpty or FMessage.Trim.IsEmpty then
    Result := AError
  else
    Result := FMessage;
end;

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

  if AValue.IsList then
  begin
    // TList<T> / TObjectList<T>: validated like an array. A nil list is not validated.
    lList := AValue.GetValue(AObject).AsObject;
    if Assigned(lList) then
      Result := Self.ValidateItems(lName, lList.InvokeMethod('ToArray', []));
  end
  else if (AValue.PropertyType is TRttiDynamicArrayType) or
          (AValue.PropertyType is TRttiArrayType) then
    Result := Self.ValidateItems(lName, AValue.GetValue(AObject))
  else
    Result := ToResult(lName, Self.ValidateByType(AValue.GetValue(AObject)));
end;

function TCustomAttributeValidation.ValidateByType(const AValue: TValue): String;
begin
  try
    Result := Self.Customize(Self.ValidateByKind(AValue));
  except
    // invalid data reported by exception; every other exception propagates
    on E: EValidationError do
      Result := Self.Customize(ErrorMessage(E));
  end;
end;

function TCustomAttributeValidation.ValidateByKind(const AValue: TValue): String;
begin
  case AValue.Kind of
    tkChar, tkWChar, tkString, tkLString, tkWString, tkUString:
      Result := Self.ValidateString(AValue.AsString);

    tkInteger:
      Result := Self.ValidateInteger(AValue.AsInteger);

    tkInt64:
      Result := Self.ValidateInteger(AValue.AsInt64);

    tkFloat:
      if IsDateTimeType(AValue.TypeInfo) then
        Result := Self.ValidateDateTime(AValue.AsExtended)
      else
        Result := Self.ValidateFloat(AValue.AsExtended);

    tkEnumeration:
      if AValue.TypeInfo = TypeInfo(Boolean) then
        Result := Self.ValidateBoolean(AValue.AsBoolean)
      else
        Result := Self.ValidateValue(AValue);
  else
    Result := Self.ValidateValue(AValue);
  end;
end;

function TCustomAttributeValidation.ValidateItems(const AFieldName: String;
  const AItems: TValue): TValidateResult;
var
  I      : Integer;
  lCount : Integer;
  lError : String;
  lItem  : String;
begin
  // a nil dynamic array comes as an empty TValue: it is an array with no items
  if AItems.IsEmpty then
    lCount := 0
  else
    lCount := AItems.GetArrayLength;

  // the rule for the whole array first, then one "[index] message" per invalid item
  try
    lError := Self.Customize(Self.ValidateCount(lCount));
  except
    on E: EValidationError do
      lError := Self.Customize(ErrorMessage(E));
  end;

  for I := 0 to Pred(lCount) do
  begin
    lItem := Self.ValidateByType(AItems.GetArrayElement(I));

    if lItem.Trim.IsEmpty then Continue;

    if not lError.IsEmpty then
      lError := lError + '; ';

    lError := lError + Format('[%d] %s', [I, lItem]);
  end;

  Result := ToResult(AFieldName, lError);
end;

function TCustomAttributeValidation.ValidateString(const AValue: String): String;
begin
  Result := '';
end;

function TCustomAttributeValidation.ValidateInteger(const AValue: Int64): String;
begin
  Result := '';
end;

function TCustomAttributeValidation.ValidateFloat(const AValue: Extended): String;
begin
  Result := '';
end;

function TCustomAttributeValidation.ValidateBoolean(const AValue: Boolean): String;
begin
  Result := Self.ValidateValue(TValue.From<Boolean>(AValue));
end;

function TCustomAttributeValidation.ValidateDateTime(const AValue: TDateTime): String;
begin
  Result := Self.ValidateValue(TValue.From<TDateTime>(AValue));
end;

function TCustomAttributeValidation.ValidateValue(const AValue: TValue): String;
begin
  Result := '';

  // nothing to say about enums (Boolean included), TDateTime, sets and objects
  // unless a validator overrides this method
  if AValue.Kind in [tkUnknown, tkEnumeration, tkSet, tkClass, tkFloat] then Exit;

  raise Exception.CreateFmt(
    'Validation attribute %s is not supported on values of type %s',
    [Self.ClassName, string(AValue.TypeInfo.Name)]);
end;

function TCustomAttributeValidation.ValidateCount(const ACount: Integer): String;
begin
  Result := '';
end;

{ NotEmpty }

function NotEmpty.ValidateString(const AValue: String): String;
begin
  Result := '';
  if AValue.Trim.IsEmpty then
    Result := 'value cannot be empty';
end;

function NotEmpty.ValidateCount(const ACount: Integer): String;
begin
  Result := '';
  if ACount = 0 then
    Result := 'array cannot be empty';
end;

{ Between }

function Between.ValidateInteger(const AValue: Int64): String;
begin
  Result := '';
  if (AValue < Self.MinInt64) or (AValue > Self.MaxInt64) then
    Result := Format('value must be between %d and %d', [Self.MinInt64, Self.MaxInt64]);
end;

function Between.ValidateString(const AValue: String): String;
begin
  Result := '';
  // on strings the LENGTH is validated
  if (AValue.Length < Self.MinInt64) or (AValue.Length > Self.MaxInt64) then
    Result := Format('value must be between %d and %d', [Self.MinInt64, Self.MaxInt64]);
end;

function Between.ValidateFloat(const AValue: Extended): String;
begin
  Result := '';
  if (AValue < Self.MinExtended) or (AValue > Self.MaxExtended) then
    Result := Format('value must be between %g and %g', [Self.MinExtended, Self.MaxExtended]);
end;

constructor Between.Create(AMin, AMax: Extended; const AMessage: String);
begin
  inherited Create(AMessage);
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

constructor Between.Create(AMin, AMax: Int64; const AMessage: String);
begin
  inherited Create(AMessage);
  Self.MinInt64 := AMin;
  Self.MaxInt64 := AMax;

  // Keep the float limits in sync, so a float property
  // is validated against the same range.
  Self.MinExtended := AMin;
  Self.MaxExtended := AMax;
end;

{ MinAttribute }

constructor MinAttribute.Create(ALimit: Extended; const AMessage: String);
begin
  inherited Create(AMessage);
  FLimitExtended := ALimit;

  // ceil(ALimit): the smallest integer that satisfies the limit
  FLimitInt64 := Trunc(ALimit);
  if FLimitInt64 < ALimit then
    Inc(FLimitInt64);
end;

constructor MinAttribute.Create(ALimit: Int64; const AMessage: String);
begin
  inherited Create(AMessage);
  FLimitInt64    := ALimit;
  FLimitExtended := ALimit;
end;

function MinAttribute.ValidateInteger(const AValue: Int64): String;
begin
  Result := '';
  if AValue < FLimitInt64 then
    Result := Format('value must be at least %d', [FLimitInt64]);
end;

function MinAttribute.ValidateFloat(const AValue: Extended): String;
begin
  Result := '';
  if AValue < FLimitExtended then
    Result := Format('value must be at least %g', [FLimitExtended]);
end;

{ MaxAttribute }

constructor MaxAttribute.Create(ALimit: Extended; const AMessage: String);
begin
  inherited Create(AMessage);
  FLimitExtended := ALimit;

  // floor(ALimit): the largest integer that satisfies the limit
  FLimitInt64 := Trunc(ALimit);
  if FLimitInt64 > ALimit then
    Dec(FLimitInt64);
end;

constructor MaxAttribute.Create(ALimit: Int64; const AMessage: String);
begin
  inherited Create(AMessage);
  FLimitInt64    := ALimit;
  FLimitExtended := ALimit;
end;

function MaxAttribute.ValidateInteger(const AValue: Int64): String;
begin
  Result := '';
  if AValue > FLimitInt64 then
    Result := Format('value must be at most %d', [FLimitInt64]);
end;

function MaxAttribute.ValidateFloat(const AValue: Extended): String;
begin
  Result := '';
  if AValue > FLimitExtended then
    Result := Format('value must be at most %g', [FLimitExtended]);
end;

{ StringLength }

constructor StringLength.Create(AMin, AMax: Integer; const AMessage: String);
begin
  inherited Create(AMessage);
  FMin := AMin;
  FMax := AMax;
end;

function StringLength.ValidateString(const AValue: String): String;
begin
  Result := '';
  if (AValue.Length < FMin) or (AValue.Length > FMax) then
    Result := Format('length must be between %d and %d', [FMin, FMax]);
end;

{ MaxLength }

constructor MaxLength.Create(AMax: Integer; const AMessage: String);
begin
  inherited Create(AMessage);
  FMax := AMax;
end;

function MaxLength.ValidateString(const AValue: String): String;
begin
  Result := '';
  if AValue.Length > FMax then
    Result := Format('length must be at most %d', [FMax]);
end;

{ Regex }

constructor Regex.Create(const APattern, AMessage: String);
begin
  inherited Create(AMessage);
  FPattern := APattern;
end;

function Regex.ValidateString(const AValue: String): String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, FPattern) then
    Result := 'value does not match the expected format';
end;

{ Email }

function Email.ValidateString(const AValue: String): String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, EMAIL_PATTERN) then
    Result := 'value must be a valid e-mail';
end;

{ MustBeIn }

constructor MustBeIn.Create(APossibleValues: String; ASeparator: String;
  ACaseSensitive: Boolean; const AMessage: String);
var
  I: Integer;
begin
  inherited Create(AMessage);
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

function MustBeIn.ValidateString(const AValue: String): String;
begin
  Result := '';

  if not Self.Contains(AValue) then
    Result := Format('value must be in [%s]', [string.Join(',', FPossibleValues)]);
end;

function MustBeIn.ValidateInteger(const AValue: Int64): String;
begin
  Result := Self.ValidateString(IntToStr(AValue));
end;

{ MinLength }

constructor MinLength.Create(AMin: Integer; const AMessage: String);
begin
  inherited Create(AMessage);
  FMin := AMin;
end;

function MinLength.ValidateString(const AValue: String): String;
begin
  Result := '';
  if AValue.Length < FMin then
    Result := Format('length must be at least %d', [FMin]);
end;

{ Positive }

function Positive.ValidateInteger(const AValue: Int64): String;
begin
  Result := '';
  if AValue <= 0 then
    Result := 'value must be positive';
end;

function Positive.ValidateFloat(const AValue: Extended): String;
begin
  Result := '';
  if AValue <= 0 then
    Result := 'value must be positive';
end;

{ MinItems }

constructor MinItems.Create(AMin: Integer; const AMessage: String);
begin
  inherited Create(AMessage);
  FMin := AMin;
end;

function MinItems.ValidateCount(const ACount: Integer): String;
begin
  Result := '';
  if ACount < FMin then
    Result := Format('at least %d items', [FMin]);
end;

{ ItemCount }

constructor ItemCount.Create(AMin, AMax: Integer; const AMessage: String);
begin
  inherited Create(AMessage);
  FMin := AMin;
  FMax := AMax;
end;

function ItemCount.ValidateCount(const ACount: Integer): String;
begin
  Result := '';
  if (ACount < FMin) or (ACount > FMax) then
    Result := Format('items must be between %d and %d', [FMin, FMax]);
end;

{ Required }

function Required.ValidateValue(const AValue: TValue): String;
begin
  Result := '';

  // a nil object comes as an empty TValue (or a class TValue holding nil)
  if AValue.IsEmpty or ((AValue.Kind = tkClass) and (AValue.AsObject = nil)) then
    Result := 'value is required';
end;

{ AssertTrue }

function AssertTrue.ValidateBoolean(const AValue: Boolean): String;
begin
  Result := '';
  if not AValue then
    Result := 'value must be true';
end;

{ Past }

function Past.ValidateDateTime(const AValue: TDateTime): String;
begin
  Result := '';
  if AValue >= Now then
    Result := 'date must be in the past';
end;

{ Future }

function Future.ValidateDateTime(const AValue: TDateTime): String;
begin
  Result := '';
  if AValue <= Now then
    Result := 'date must be in the future';
end;

{ Url }

function Url.ValidateString(const AValue: String): String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, URL_PATTERN, [roIgnoreCase]) then
    Result := 'value must be a valid URL (http or https)';
end;

{ Uuid }

function Uuid.ValidateString(const AValue: String): String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, UUID_PATTERN) then
    Result := 'value must be a valid UUID';
end;

{ IPv4 }

function IPv4.ValidateString(const AValue: String): String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, IPV4_PATTERN) then
    Result := 'value must be a valid IPv4 address';
end;

{ Numeric }

function Numeric.ValidateString(const AValue: String): String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, '^[0-9]+$') then
    Result := 'value must contain only digits';
end;

{ Alphanumeric }

function Alphanumeric.ValidateString(const AValue: String): String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  if not TRegEx.IsMatch(AValue, '^[A-Za-z0-9]+$') then
    Result := 'value must contain only letters and digits';
end;

{ Cpf }

function Cpf.ValidateString(const AValue: String): String;
var
  lCpf: String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  lCpf := StripMask(AValue);

  if (not TRegEx.IsMatch(lCpf, '^[0-9]{11}$')) or AllCharsEqual(lCpf) or
     (CheckDigit(lCpf, 9, False)  <> Ord(lCpf.Chars[9])  - 48) or
     (CheckDigit(lCpf, 10, False) <> Ord(lCpf.Chars[10]) - 48) then
    Result := 'value must be a valid CPF';
end;

{ Cnpj }

function Cnpj.ValidateString(const AValue: String): String;
var
  lCnpj: String;
begin
  Result := '';

  if AValue.IsEmpty then Exit;

  lCnpj := StripMask(AValue).ToUpper;

  // 12 alphanumeric chars + 2 numeric check digits
  if (not TRegEx.IsMatch(lCnpj, '^[0-9A-Z]{12}[0-9]{2}$')) or AllCharsEqual(lCnpj) or
     (CheckDigit(lCnpj, 12, True) <> Ord(lCnpj.Chars[12]) - 48) or
     (CheckDigit(lCnpj, 13, True) <> Ord(lCnpj.Chars[13]) - 48) then
    Result := 'value must be a valid CNPJ';
end;

end.
