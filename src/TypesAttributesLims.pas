unit TypesAttributesLims;

interface

uses
  System.Rtti, System.Generics.Collections, System.Classes;

type
  TValidateResults = TObjectDictionary<String,TList<String>>;
  TValidateResult  = TPair<string, string>;

  TCustomAttributeValidation = class(TCustomAttribute)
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

  NotEmpty = class(TCustomAttributeValidation)
    function Check(AFieldName:String; AValue:String): TValidateResult; overload; override;
  end;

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

  MustBeIn = class(TCustomAttributeValidation)
  private
    PossibleValues: TArray<String>;
  public
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
    constructor Create(APossibleValues: String ; ASeparator: String = ',');
  end;


implementation uses
  GBJSON.RTTI, System.SysUtils, TypesHelpersLims, System.RegularExpressions;


{ TCustomAttributeValidation }

function TCustomAttributeValidation.Check(AObject: TObject;
  AValue: TRttiProperty): TValidateResult;
begin
  Result := Default(TValidateResult);

  if not AValue.IsReadable then Exit;

  if AValue.IsArray then
    Result := Self.Check(AValue.Name, AValue.GetValue(AObject), AValue.GetListType(AObject))
  else if AValue.IsString then
    Result := Self.Check(AValue.Name, AValue.GetValue(AObject).AsString)
  else if AValue.IsInteger then
    Result := Self.Check(AValue.Name, AValue.GetValue(AObject).AsInteger)
  else if AValue.IsInt64 then
    Result := Self.Check(AValue.Name, AValue.GetValue(AObject).AsInt64)
  else if AValue.IsFloat then
    Result := Self.Check(AValue.Name, AValue.GetValue(AObject).AsExtended)
  else if AValue.IsEnum then
    raise ENotImplemented.Create('Function not implemented')
  else
    raise Exception.Create('Attribute must be only in simple types (string, integer, int64 and enum)');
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
  lElement       : TValue;
  lArrayString   : TArray<String>;
  lArrayInt64    : TArray<Int64>;
  lArrayExtended : TArray<Extended>;
  lArrayInteger  : TArray<Integer>;
  lLength        : Integer;
begin
  Result := Default(TValidateResult);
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
  end
  else if ATypeInfo.TypeKind.IsEnum then
    raise ENotImplemented.Create('Ainda não foi implementado');
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<String>): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<Integer>): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<Int64>): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName: String;
  AValue: TArray<Extended>): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

{ NotEmpty }

function NotEmpty.Check(AFieldName:String; AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult);
  if AValue.Trim.IsEmpty then
    Result := TValidateResult.Create(AFieldName,'value cannot be empty');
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

{ MustBeIn }

function MustBeIn.Check(AFieldName: String; AValue: String): TValidateResult;
var
  lValue: String;
begin
  inherited;
  for lValue in Self.PossibleValues do
    if SameText(lValue,AValue) then Exit;

  Result := TValidateResult.Create(
    AFieldName,
    Format('Value must be in [%s]', [Self.PossibleValues.Fold(',')])
  );
end;

constructor MustBeIn.Create(APossibleValues: String; ASeparator: String = ',');
begin
  Self.PossibleValues := APossibleValues.Split([ASeparator]);
end;

end.
