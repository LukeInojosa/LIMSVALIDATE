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
    function Check(AFieldName:String; AValue: String)       : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: Integer)      : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: Int64)        : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: Boolean)      : TValidateResult; overload; virtual;
    function Check(AFieldName:String; AValue: Extended)     : TValidateResult; overload; virtual;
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

  if AValue.IsString then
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

function TCustomAttributeValidation.Check(AFieldName:String; AValue: Boolean): TValidateResult;
begin
  Result := Default(TValidateResult);
end;

function TCustomAttributeValidation.Check(AFieldName:String; AValue: Extended): TValidateResult;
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
end;

constructor Between.Create(AMin, AMax: Int64);
begin
  Self.MinInt64 := AMin;
  Self.MaxInt64 := AMax;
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
