unit Tests;

interface
uses
  DUnitX.TestFramework,
  System.Generics.Collections,
  System.Generics.Defaults,
  System.Rtti,
  System.Math,
  GBJSON.Attributes,
  Lims.Validate.Parser,
  Lims.Validate.Attributes;

type
  // ---- custom validators (the same ones shown in the README) ----

  /// <summary>String must start with the given prefix.</summary>
  StartsWith = class(TCustomAttributeValidation)
  private
    FPrefix: String;
  public
    constructor Create(const APrefix: String);
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>Integer must be a multiple of the given factor.</summary>
  MultipleOf = class(TCustomAttributeValidation)
  private
    FFactor: Int64;
  public
    constructor Create(AFactor: Int64);
    // covers Integer and Int64
    function ValidateInteger(const AValue: Int64): String; override;
  end;

  /// <summary>Object must not be nil (validator on a non simple type).</summary>
  NotNil = class(TCustomAttributeValidation)
  public
    function ValidateValue(const AValue: TValue): String; override;
  end;

  /// <summary>Enum must not be its first option.</summary>
  NotFirstOption = class(TCustomAttributeValidation)
  public
    function ValidateValue(const AValue: TValue): String; override;
  end;

  /// <summary>TDateTime must be in the future.</summary>
  FutureDate = class(TCustomAttributeValidation)
  public
    function ValidateDateTime(const AValue: TDateTime): String; override;
  end;

  /// <summary>Boolean must be True.</summary>
  MustBeTrue = class(TCustomAttributeValidation)
  public
    function ValidateBoolean(const AValue: Boolean): String; override;
  end;

  /// <summary>Array/list must have at most the given number of items.</summary>
  MaxItems = class(TCustomAttributeValidation)
  private
    FMax: Integer;
  public
    constructor Create(AMax: Integer);
    function ValidateCount(const ACount: Integer): String; override;
  end;

  /// <summary>Reports invalid data by raising EValidationError.</summary>
  OnlyDigits = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>Same, for the whole array.</summary>
  AtMostByException = class(TCustomAttributeValidation)
  private
    FMax: Integer;
  public
    constructor Create(AMax: Integer);
    function ValidateCount(const ACount: Integer): String; override;
  end;

  /// <summary>Raises EValidationError without a message.</summary>
  FailsWithoutMessage = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  /// <summary>A validator with a bug: raises something that is not EValidationError.</summary>
  Crashes = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

  TDocs = class
  private
    Fdoc: string;
    Fcodigos: TArray<String>;
    Foutro: string;
  public
    [OnlyDigits]
    property doc: string read Fdoc write Fdoc;
    [OnlyDigits]
    [AtMostByException(2)]
    property codigos: TArray<String> read Fcodigos write Fcodigos;
    [FailsWithoutMessage]
    property outro: string read Foutro write Foutro;
  end;

  TComBug = class
  private
    Fx: string;
  public
    [Crashes]
    property x: string read Fx write Fx;
  end;

  TPedidoCustom = class
  private
    Fcodigo: string;
    Fquantidade: Integer;
    Flotes: TArray<Integer>;
  public
    [StartsWith('PED-')]
    property codigo: string read Fcodigo write Fcodigo;
    [MultipleOf(5)]
    property quantidade: Integer read Fquantidade write Fquantidade;
    // arrays are validated item by item, with no extra code in the validator
    [MultipleOf(5)]
    property lotes: TArray<Integer> read Flotes write Flotes;
  end;

  TUsuario = class
  private
    Fnome: string;
    Fidade: integer;
    Flike_cats: string;
    Fsalario: Double;
  public
    [NotEmpty]
    [Between(5,50)]
    property nome: string read Fnome write Fnome;
    [Between(18,100)]
    property idade: integer read Fidade write Fidade;
    [MustBeIn('sim,não')]
    property like_cats: string read Flike_cats write Flike_cats;
    [Between(1000.00,1900.00)]
    property salario: Double read Fsalario write Fsalario;
  end;

  TProduto = class
  private
    Fpreco: Double;
    Fquantidade: Integer;
  public
    // integer limits on a float property
    [Between(0,100)]
    property preco: Double read Fpreco write Fpreco;
    // float limits on an integer property
    [Between(0.5,10.5)]
    property quantidade: Integer read Fquantidade write Fquantidade;
  end;

  TPedido = class
  private
    Fcliente: TUsuario;
    Fproduto: TProduto;
    Fobservacao: string;
  public
    destructor Destroy; override;
    property cliente: TUsuario read Fcliente write Fcliente;
    property produto: TProduto read Fproduto write Fproduto;
    [NotEmpty]
    property observacao: string read Fobservacao write Fobservacao;
  end;

  TCor = (corAzul, corVerde);

  TAgenda = class
  private
    Fcliente: TUsuario;
    Fcor: TCor;
    Fdata: TDateTime;
    Faceite: Boolean;
  public
    destructor Destroy; override;
    [NotNil]
    property cliente: TUsuario read Fcliente write Fcliente;
    [NotFirstOption]
    property cor: TCor read Fcor write Fcor;
    [FutureDate]
    property data: TDateTime read Fdata write Fdata;
    [MustBeTrue]
    property aceite: Boolean read Faceite write Faceite;
  end;


  /// <summary>Cross-field rules through IValidatable.</summary>
  TCadastroSenha = class(TSingletonImplementation, IValidatable)
  private
    Fsenha: string;
    Fconfirmacao: string;
    Finicio: Integer;
    Ffim: Integer;
  public
    [NotEmpty]
    property senha: string read Fsenha write Fsenha;
    property confirmacao: string read Fconfirmacao write Fconfirmacao;
    property inicio: Integer read Finicio write Finicio;
    [Min(0)]
    property fim: Integer read Ffim write Ffim;
    procedure Validate(const AErrors: IValidationErrors);
  end;

  TLoteCadastros = class
  private
    Fprincipal: TCadastroSenha;
    Foutros: TObjectList<TCadastroSenha>;
  public
    constructor Create;
    destructor Destroy; override;
    property principal: TCadastroSenha read Fprincipal write Fprincipal;
    property outros: TObjectList<TCadastroSenha> read Foutros write Foutros;
  end;

  TPonto = record
    X, Y: Integer;
  end;

  TComRecord = class
  private
    Fponto: TPonto;
  public
    [Min(1)]
    property ponto: TPonto read Fponto write Fponto;
  end;

  TLista = class
  private
    Ftags: TArray<String>;
    Fnotas: TArray<Integer>;
    Fpesos: TArray<Double>;
    Fopcoes: TArray<String>;
    Fcor: TCor;
  public
    [NotEmpty]
    property tags: TArray<String> read Ftags write Ftags;
    [Between(1,10)]
    property notas: TArray<Integer> read Fnotas write Fnotas;
    [Between(0.0,1.0)]
    property pesos: TArray<Double> read Fpesos write Fpesos;
    [MustBeIn('a,b')]
    property opcoes: TArray<String> read Fopcoes write Fopcoes;
    // enums are not validated: must be ignored, not raise
    [NotEmpty]
    [Between(1,2)]
    property cor: TCor read Fcor write Fcor;
  end;

  TItem = class
  private
    Fnome: string;
    Fqtd: Integer;
  public
    [NotEmpty]
    property nome: string read Fnome write Fnome;
    [Between(1,10)]
    property qtd: Integer read Fqtd write Fqtd;
  end;

  TMochila = class
  private
    Fnomes: TArray<String>;
    Fobjs: TObjectList<TItem>;
  public
    constructor Create;
    destructor Destroy; override;
    [MaxItems(2)]
    [StartsWith('x')]
    property nomes: TArray<String> read Fnomes write Fnomes;
    // object lists: the count rules apply, the items are validated recursively
    [NotEmpty]
    [MaxItems(2)]
    property objs: TObjectList<TItem> read Fobjs write Fobjs;
  end;

  TCarrinho = class
  private
    Fitens: TObjectList<TItem>;
    Fcodigos: TList<String>;
    Fvalores: TList<Integer>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure DropLists;
    function AddItem(const ANome: String; AQtd: Integer): TCarrinho;
    property itens: TObjectList<TItem> read Fitens write Fitens;
    [NotEmpty]
    [MustBeIn('a,b')]
    property codigos: TList<String> read Fcodigos write Fcodigos;
    [Between(1,10)]
    property valores: TList<Integer> read Fvalores write Fvalores;
  end;

  TFixos = array[0..2] of Integer;
  TCores = set of TCor;

  TCadastro = class
  private
    Fcodigo: string;
    Fsigla: string;
    Fcep: string;
    Fcpf: string;
    Femail: string;
    Fidade: Integer;
    Fdesconto: Double;
    Flote: Integer;
    Fnivel: Integer;
    Fflag: string;
    Fnome: string;
    Fativo: Boolean;
    Fdata: TDateTime;
    Ffixos: TFixos;
    Fcores: TCores;
  public
    [StringLength(3,5)]
    property codigo: string read Fcodigo write Fcodigo;
    [MaxLength(4)]
    property sigla: string read Fsigla write Fsigla;
    [Regex('^\d{3}$')]
    property cep: string read Fcep write Fcep;
    [Regex('^\d{3}$', 'cpf invalido')]
    property cpf: string read Fcpf write Fcpf;
    [Email]
    property email: string read Femail write Femail;
    [Min(18)]
    [Max(65)]
    property idade: Integer read Fidade write Fidade;
    [Min(0.5)]
    [Max(1.0)]
    property desconto: Double read Fdesconto write Fdesconto;
    // float limit on an integer property
    [Min(0.5)]
    property lote: Integer read Flote write Flote;
    // items are trimmed; works on integers
    [MustBeIn(' 1, 2 ,3 ')]
    property nivel: Integer read Fnivel write Fnivel;
    // case sensitive
    [MustBeIn('SIM,NAO', ',', True)]
    property flag: string read Fflag write Fflag;
    // error key must be the JSON name
    [JSONProp('nome_completo')]
    [NotEmpty]
    property nome: string read Fnome write Fnome;
    // types that are ignored, not an error
    [Min(1)]
    property ativo: Boolean read Fativo write Fativo;
    [Min(1)]
    property data: TDateTime read Fdata write Fdata;
    [NotEmpty]
    property cores: TCores read Fcores write Fcores;
    // static array
    [Between(1,5)]
    property fixos: TFixos read Ffixos write Ffixos;
  end;

  TWrapper = class
  private
    Fitem: TItem;
    Fitens: TObjectList<TItem>;
    Farr: TArray<TItem>;
  public
    constructor Create;
    destructor Destroy; override;
    [JSONProp('dados_item')]
    property item: TItem read Fitem write Fitem;
    [JSONProp('lista_itens')]
    property itens: TObjectList<TItem> read Fitens write Fitens;
    property arr: TArray<TItem> read Farr write Farr;
  end;

  TNo = class
  private
    Fnome: string;
    Fproximo: TNo;
  public
    [NotEmpty]
    property nome: string read Fnome write Fnome;
    property proximo: TNo read Fproximo write Fproximo;
  end;

  /// <summary>
  ///   Tests of the validation framework: built-in attributes, nested objects, arrays and lists,
  ///   custom validators (every Validate* method and EValidationError) and cross-field rules.
  ///   The model classes above are the objects the tests validate.
  /// </summary>
  [TestFixture]
  TTests = class(TObject)
  public
    /// <summary>
    ///   Nothing to prepare: every test builds its own objects.
    /// </summary>
    [Setup]
    procedure Setup;
    /// <summary>
    ///   Nothing to release: every test frees its own objects.
    /// </summary>
    [TearDown]
    procedure TearDown;
    // ---- Parser<T> end to end ----

    /// <summary>
    ///   JSON with invalid data converted by Parser&lt;TUsuario&gt;. Every field fails and all the messages
    ///   come back: NotEmpty + Between on the same string (two messages on "nome"), Between on an
    ///   integer, MustBeIn on a string and Between on a Double. The parsed object keeps the values.
    /// </summary>
    [Test]
    procedure Test1;
    /// <summary>
    ///   Valid JSON: ValidateFields returns nil (no errors) and the object has the parsed values.
    /// </summary>
    [Test]
    procedure Test2;
    // ---- Between: integer and float limits ----

    /// <summary>
    ///   Between(0,100) (integer limits) on a Double: 50.5 is valid, 100.5 is not.
    /// </summary>
    [Test]
    procedure BetweenIntegerLimitsOnFloat;
    /// <summary>
    ///   Between(0.5,10.5) (float limits) on an Integer: 0 and 11 are invalid, 1 and 10 are valid.
    /// </summary>
    [Test]
    procedure BetweenFloatLimitsOnInteger;
    // ---- Nested objects ----

    /// <summary>
    ///   Errors of a nested object get the property name as prefix ("cliente.nome", "produto.preco");
    ///   a valid sibling field has no error. Several rules on one nested field are all reported.
    /// </summary>
    [Test]
    procedure NestedObjectKeysArePrefixed;
    /// <summary>
    ///   A nil nested object is not validated and is not an error.
    /// </summary>
    [Test]
    procedure NilNestedObjectIsIgnored;
    /// <summary>
    ///   A -> B -> A must not loop forever; the error of B is still reported ("proximo.nome").
    /// </summary>
    [Test]
    procedure CircularReferenceDoesNotLoop;
    // ---- Arrays (TArray<T>) ----

    /// <summary>
    ///   Arrays of String, Integer and Double: each item goes through the attribute and only the
    ///   invalid indexes are reported as "[index] message", joined by "; " in a single entry per field.
    /// </summary>
    [Test]
    procedure ArrayItemsAreValidated;
    /// <summary>
    ///   Arrays whose items are all valid (MustBeIn is case-insensitive) produce no errors.
    /// </summary>
    [Test]
    procedure ValidArraysPass;
    /// <summary>
    ///   A nil array is an array with no items: [NotEmpty] reports "array cannot be empty" and the
    ///   other attributes (which have no items to check) report nothing.
    /// </summary>
    [Test]
    procedure NotEmptyRejectsEmptyArray;
    // ---- Enums ----

    /// <summary>
    ///   Enums are ignored by the built-in attributes: [NotEmpty] and [Between] on an enum do not
    ///   raise and do not report errors.
    /// </summary>
    [Test]
    procedure EnumPropertiesAreIgnored;
    // ---- Lists (TList<T>, TObjectList<T>) ----

    /// <summary>
    ///   TObjectList&lt;T&gt; of objects: each item is validated recursively and its errors are keyed
    ///   "itens[1].nome"; valid items ("itens[0]") have no errors.
    /// </summary>
    [Test]
    procedure ObjectListItemsAreValidated;
    /// <summary>
    ///   TList&lt;String&gt; and TList&lt;Integer&gt; are validated item by item, like arrays ("[1] ...").
    /// </summary>
    [Test]
    procedure ScalarListsAreValidated;
    /// <summary>
    ///   An empty (not nil) list fails [NotEmpty] with "array cannot be empty".
    /// </summary>
    [Test]
    procedure NotEmptyRejectsEmptyList;
    /// <summary>
    ///   A nil list is not validated and does not raise (known limitation, unlike a nil array).
    /// </summary>
    [Test]
    procedure NilListsAreIgnored;
    /// <summary>
    ///   Lists with valid items (scalars and objects) produce no errors.
    /// </summary>
    [Test]
    procedure ValidListsPass;
    // ---- Built-in attributes ----

    /// <summary>
    ///   [StringLength(3,5)]: too short, too long and inside the range.
    /// </summary>
    [Test]
    procedure StringLengthAttribute;
    /// <summary>
    ///   [MaxLength(4)]: too long fails; exactly the limit and empty are valid.
    /// </summary>
    [Test]
    procedure MaxLengthAttribute;
    /// <summary>
    ///   [Regex]: default message, custom message, and an empty string is accepted (use NotEmpty to
    ///   require a value).
    /// </summary>
    [Test]
    procedure RegexAttribute;
    /// <summary>
    ///   [Email]: several valid and invalid addresses; an empty string is accepted.
    /// </summary>
    [Test]
    procedure EmailAttribute;
    /// <summary>
    ///   [Min]/[Max] on Integer and Double (the limit itself is valid) and [Min(0.5)] on an Integer
    ///   (0 fails, 1 passes).
    /// </summary>
    [Test]
    procedure MinAndMaxAttributes;
    /// <summary>
    ///   [MustBeIn] trims the items of the list and works on integers; the message lists the options.
    /// </summary>
    [Test]
    procedure MustBeInTrimsAndAcceptsIntegers;
    /// <summary>
    ///   [MustBeIn(..., True)] distinguishes upper and lower case.
    /// </summary>
    [Test]
    procedure MustBeInCanBeCaseSensitive;
    // ---- Name of the field in the errors (JSONProp) ----

    /// <summary>
    ///   The error key is the name of the field in the JSON ([JSONProp]), not the Delphi property name.
    /// </summary>
    [Test]
    procedure ErrorKeyIsTheJSONName;
    /// <summary>
    ///   The JSON name is also used in the prefix of nested objects and of list items
    ///   ("dados_item.nome", "lista_itens[1].nome").
    /// </summary>
    [Test]
    procedure NestedKeysUseTheJSONName;
    // ---- Types the built-in attributes ignore, and static arrays / arrays of objects ----

    /// <summary>
    ///   [Min]/[NotEmpty] on Boolean, TDateTime and set properties are ignored (no error, no exception).
    /// </summary>
    [Test]
    procedure BooleanDateAndSetAreIgnored;
    /// <summary>
    ///   Static arrays (array[0..2] of Integer) are validated item by item.
    /// </summary>
    [Test]
    procedure StaticArrayIsValidated;
    /// <summary>
    ///   TArray&lt;TItem&gt; (array of objects): each item is validated recursively ("arr[1].nome").
    /// </summary>
    [Test]
    procedure ArrayOfObjectsIsValidated;
    // ---- Custom validators (the ones shown in the README) ----

    /// <summary>
    ///   Custom validator on a string (StartsWith, overrides ValidateString).
    /// </summary>
    [Test]
    procedure CustomValidatorOnString;
    /// <summary>
    ///   Custom validator on Integer (MultipleOf, overrides only ValidateInteger) and on a TArray&lt;Integer&gt;:
    ///   the invalid items are reported with their index.
    /// </summary>
    [Test]
    procedure CustomValidatorOnIntegerAndArray;
    /// <summary>
    ///   A custom validator works with Parser&lt;T&gt; from a JSON string, like the built-in ones.
    /// </summary>
    [Test]
    procedure CustomValidatorWorksFromJson;
    /// <summary>
    ///   Custom validator on an object property (NotNil, overrides ValidateValue): a nil object fails,
    ///   an assigned one passes.
    /// </summary>
    [Test]
    procedure CustomValidatorOnObject;
    /// <summary>
    ///   Custom validator on an enum (NotFirstOption, overrides ValidateValue).
    /// </summary>
    [Test]
    procedure CustomValidatorOnEnum;
    /// <summary>
    ///   Custom validator on a TDateTime (FutureDate, overrides ValidateDateTime).
    /// </summary>
    [Test]
    procedure CustomValidatorOnDate;
    /// <summary>
    ///   Custom validator on a Boolean (MustBeTrue, overrides ValidateBoolean).
    /// </summary>
    [Test]
    procedure CustomValidatorOnBoolean;
    /// <summary>
    ///   Rule for the whole array (MaxItems, overrides ValidateCount): the count error and the errors of
    ///   the items are reported together; it also applies to a TObjectList.
    /// </summary>
    [Test]
    procedure CustomCountValidator;
    /// <summary>
    ///   [NotEmpty] on a list of objects fails when the list is empty.
    /// </summary>
    [Test]
    procedure NotEmptyAppliesToObjectLists;
    /// <summary>
    ///   A validator can be created and called directly, without a class with properties; the types it
    ///   does not override are always valid.
    /// </summary>
    [Test]
    procedure ValidatorsCanBeTestedDirectly;
    // ---- Compile-time and direct use ----

    /// <summary>
    ///   Compile-time check: System.Math is listed before this library, and Min(1,2)/Max(1,2) still
    ///   compile because the attributes are MinAttribute/MaxAttribute.
    /// </summary>
    [Test]
    procedure MinAndMaxDoNotCollideWithSystemMath;
    // ---- EValidationError and other exceptions ----

    /// <summary>
    ///   A validator that raises EValidationError (OnlyDigits): the exception message is the field error.
    /// </summary>
    [Test]
    procedure RaisedValidationErrorBecomesTheMessage;
    /// <summary>
    ///   EValidationError on array items and on ValidateCount: the exception of one item does not stop
    ///   the next ones, and the messages of the two attributes are reported in declaration order.
    /// </summary>
    [Test]
    procedure RaisedValidationErrorOnArrayItemsAndCount;
    /// <summary>
    ///   EValidationError with an empty message becomes "invalid value".
    /// </summary>
    [Test]
    procedure RaisedValidationErrorWithoutMessageUsesDefault;
    /// <summary>
    ///   An exception that is not EValidationError (a bug in the validator) is not swallowed: it
    ///   reaches the caller of ValidateProperties.
    /// </summary>
    [Test]
    procedure OtherExceptionsPropagate;
    /// <summary>
    ///   Outside the framework (calling ValidateString directly) the EValidationError reaches the caller.
    /// </summary>
    [Test]
    procedure DirectCallRaisesValidationError;
    /// <summary>
    ///   A built-in attribute on a type it cannot validate (record) raises, instead of being ignored.
    /// </summary>
    [Test]
    procedure UnsupportedTypeRaises;
    // ---- Cross-field rules (IValidatable) ----

    /// <summary>
    ///   IValidatable: a broken cross-field rule is reported on the key chosen by the rule; the empty
    ///   message added by the rule is ignored.
    /// </summary>
    [Test]
    procedure CrossFieldRuleFails;
    /// <summary>
    ///   IValidatable: when the attributes and the rule are satisfied there are no errors.
    /// </summary>
    [Test]
    procedure CrossFieldRulePasses;
    /// <summary>
    ///   IValidatable runs even when attributes failed, and its errors are merged into the same list
    ///   as the attribute errors of the same field ("fim" gets two messages).
    /// </summary>
    [Test]
    procedure CrossFieldAndAttributeErrorsMerge;
    /// <summary>
    ///   IValidatable on a nested object and on list items: the keys get the same prefix
    ///   ("principal.confirmacao", "outros[1].fim").
    /// </summary>
    [Test]
    procedure CrossFieldRuleOnNestedObjects;
    /// <summary>
    ///   IValidatable through Parser&lt;T&gt; from a JSON string.
    /// </summary>
    [Test]
    procedure CrossFieldRuleFromJson;
  end;

implementation

uses
  System.SysUtils;

{ TPedido }

destructor TPedido.Destroy;
begin
  Fcliente.Free;
  Fproduto.Free;
  inherited;
end;

{ StartsWith }

constructor StartsWith.Create(const APrefix: String);
begin
  FPrefix := APrefix;
end;

function StartsWith.ValidateString(const AValue: String): String;
begin
  Result := ''; // valid

  if not AValue.StartsWith(FPrefix) then
    Result := Format('value must start with "%s"', [FPrefix]);
end;

{ MultipleOf }

constructor MultipleOf.Create(AFactor: Int64);
begin
  FFactor := AFactor;
end;

function MultipleOf.ValidateInteger(const AValue: Int64): String;
begin
  Result := ''; // valid

  if AValue mod FFactor <> 0 then
    Result := Format('value must be a multiple of %d', [FFactor]);
end;

{ NotNil }

function NotNil.ValidateValue(const AValue: TValue): String;
begin
  Result := '';
  if AValue.IsEmpty then // a nil object comes as an empty TValue
    Result := 'value is required';
end;

{ NotFirstOption }

function NotFirstOption.ValidateValue(const AValue: TValue): String;
begin
  Result := '';
  if (AValue.Kind = tkEnumeration) and (AValue.AsOrdinal = 0) then
    Result := 'choose an option';
end;

{ FutureDate }

function FutureDate.ValidateDateTime(const AValue: TDateTime): String;
begin
  Result := '';
  if AValue <= Now then
    Result := 'date must be in the future';
end;

{ MustBeTrue }

function MustBeTrue.ValidateBoolean(const AValue: Boolean): String;
begin
  Result := '';
  if not AValue then
    Result := 'must be accepted';
end;

{ MaxItems }

constructor MaxItems.Create(AMax: Integer);
begin
  FMax := AMax;
end;

function MaxItems.ValidateCount(const ACount: Integer): String;
begin
  Result := '';
  if ACount > FMax then
    Result := Format('at most %d items', [FMax]);
end;

{ OnlyDigits }

function OnlyDigits.ValidateString(const AValue: String): String;
var
  lChar: Char;
begin
  Result := '';
  for lChar in AValue do
    if not CharInSet(lChar, ['0'..'9']) then
      raise EValidationError.Create('only digits');
end;

{ AtMostByException }

constructor AtMostByException.Create(AMax: Integer);
begin
  FMax := AMax;
end;

function AtMostByException.ValidateCount(const ACount: Integer): String;
begin
  Result := '';
  if ACount > FMax then
    raise EValidationError.CreateFmt('at most %d items', [FMax]);
end;

{ FailsWithoutMessage }

function FailsWithoutMessage.ValidateString(const AValue: String): String;
begin
  raise EValidationError.Create('');
end;

{ Crashes }

function Crashes.ValidateString(const AValue: String): String;
begin
  raise EArgumentException.Create('bug in the validator');
end;

{ TMochila }

constructor TMochila.Create;
begin
  Fobjs := TObjectList<TItem>.Create(True);
end;

destructor TMochila.Destroy;
begin
  Fobjs.Free;
  inherited;
end;

{ TCadastroSenha }

procedure TCadastroSenha.Validate(const AErrors: IValidationErrors);
begin
  if Fsenha <> Fconfirmacao then
    AErrors.Add('confirmacao', 'must match senha');

  if Ffim < Finicio then
    AErrors.Add('fim', 'must be after inicio');

  AErrors.Add('ignorado', ''); // empty messages are ignored
end;

{ TLoteCadastros }

constructor TLoteCadastros.Create;
begin
  Foutros := TObjectList<TCadastroSenha>.Create(True);
end;

destructor TLoteCadastros.Destroy;
begin
  Fprincipal.Free;
  Foutros.Free;
  inherited;
end;

function NewCadastroSenha(const ASenha, AConfirmacao: String; AInicio, AFim: Integer): TCadastroSenha;
begin
  Result := TCadastroSenha.Create;
  Result.senha       := ASenha;
  Result.confirmacao := AConfirmacao;
  Result.inicio      := AInicio;
  Result.fim         := AFim;
end;

{ TAgenda }

destructor TAgenda.Destroy;
begin
  Fcliente.Free;
  inherited;
end;

{ TWrapper }

constructor TWrapper.Create;
begin
  Fitens := TObjectList<TItem>.Create(True);
end;

destructor TWrapper.Destroy;
var
  lItem: TItem;
begin
  Fitem.Free;
  Fitens.Free;
  for lItem in Farr do
    lItem.Free;
  inherited;
end;

{ helpers }

function NewItem(const ANome: String; AQtd: Integer): TItem;
begin
  Result := TItem.Create;
  Result.nome := ANome;
  Result.qtd  := AQtd;
end;

/// returns the errors of one key joined, or '' if the key has no error
function ErrorOf(AObject: TObject; const AKey: String): String;
var
  lResult: TValidateResults;
begin
  Result := '';
  lResult := ValidateProperties(AObject);
  try
    if Assigned(lResult) and lResult.ContainsKey(AKey) then
      Result := string.Join('; ', lResult[AKey].ToArray);
  finally
    lResult.Free;
  end;
end;

/// returns every key that has an error, or '' if the object is valid
function AllErrorKeys(AObject: TObject): String;
var
  lResult: TValidateResults;
  lKey   : String;
begin
  Result := '';
  lResult := ValidateProperties(AObject);
  try
    if Assigned(lResult) then
      for lKey in lResult.Keys do
        Result := Result + lKey + ' ';
  finally
    lResult.Free;
  end;
  Result := Result.Trim;
end;

function NewCadastro: TCadastro;
var
  lFixos: TFixos;
begin
  Result := TCadastro.Create;
  Result.codigo   := 'abc';
  Result.sigla    := 'ab';
  Result.cep      := '123';
  Result.cpf      := '123';
  Result.email    := 'a@b.com';
  Result.idade    := 30;
  Result.desconto := 0.7;
  Result.lote     := 1;
  Result.nivel    := 2;
  Result.flag     := 'SIM';
  Result.nome     := 'x';
  Result.cores    := [corAzul];
  lFixos[0] := 1; lFixos[1] := 2; lFixos[2] := 3;
  Result.fixos    := lFixos;
end;

{ TCarrinho }

constructor TCarrinho.Create;
begin
  Fitens   := TObjectList<TItem>.Create(True);
  Fcodigos := TList<String>.Create;
  Fvalores := TList<Integer>.Create;
end;

destructor TCarrinho.Destroy;
begin
  Fitens.Free;
  Fcodigos.Free;
  Fvalores.Free;
  inherited;
end;

procedure TCarrinho.DropLists;
begin
  FreeAndNil(Fitens);
  FreeAndNil(Fcodigos);
  FreeAndNil(Fvalores);
end;

function TCarrinho.AddItem(const ANome: String; AQtd: Integer): TCarrinho;
var
  lItem: TItem;
begin
  lItem := TItem.Create;
  lItem.nome := ANome;
  lItem.qtd  := AQtd;
  Fitens.Add(lItem);
  Result := Self;
end;

{ TTests }

procedure TTests.Setup;
begin

end;

procedure TTests.TearDown;
begin

end;

procedure TTests.Test1;
var
  lUsuario: Parser<TUsuario>;
  lResult : TValidateResults;
begin
  lUsuario := '{"nome": "", "idade": 10, "like_cats": "muito", "salario": 999.99}';
  lResult  := lUsuario.ValidateFields;
  try
    Assert.IsTrue(Assigned(lResult));
    Assert.IsTrue(lResult.Count > 0);
    Assert.AreEqual('value cannot be empty',lResult['nome'][0]);
    Assert.Contains(lResult['nome'][1],'value must be between');
    Assert.Contains(lResult['idade'][0],'value must be between');
    Assert.Contains(lResult['like_cats'][0], 'value must be in');
    Assert.Contains(lResult['salario'][0], 'value must be between');
    Assert.AreEqual(10, lUsuario.data.idade);
  finally
    lResult.Free;
    lUsuario.Free;
  end;
end;                    

procedure TTests.Test2;
var
  lUsuario: Parser<TUsuario>;
  lResult : TValidateResults;
begin
  lUsuario := '{"nome": "lucas inojosa", "idade": 24, "like_cats": "SIM","salario": 1900}';
  lResult  := lUsuario.ValidateFields;
  try
    Assert.IsNull(lResult);
    Assert.AreEqual(24, lUsuario.data.idade);
    Assert.AreEqual('SIM', lUsuario.data.like_cats);
    Assert.AreEqual('lucas inojosa', lUsuario.data.nome);
  finally
    lResult.Free;
    lUsuario.Free;
  end;
end;

procedure TTests.BetweenIntegerLimitsOnFloat;
var
  lProduto: TProduto;
  lResult : TValidateResults;
begin
  lProduto := TProduto.Create;
  try
    lProduto.quantidade := 1;

    lProduto.preco := 50.5;
    lResult := ValidateProperties(lProduto);
    try
      Assert.IsNull(lResult, 'Between(0,100) must accept 50.5');
    finally
      lResult.Free;
    end;

    lProduto.preco := 100.5;
    lResult := ValidateProperties(lProduto);
    try
      Assert.IsNotNull(lResult);
      Assert.IsTrue(lResult.ContainsKey('preco'));
    finally
      lResult.Free;
    end;
  finally
    lProduto.Free;
  end;
end;

procedure TTests.BetweenFloatLimitsOnInteger;
var
  lProduto: TProduto;
  lResult : TValidateResults;
  lCase   : Integer;
begin
  lProduto := TProduto.Create;
  try
    lProduto.preco := 10;

    // 0 and 11 are out of [0.5, 10.5]; 1 and 10 are inside
    for lCase in [0, 1, 10, 11] do
    begin
      lProduto.quantidade := lCase;
      lResult := ValidateProperties(lProduto);
      try
        if lCase in [1, 10] then
          Assert.IsNull(lResult, 'quantidade ' + lCase.ToString + ' must be valid')
        else
        begin
          Assert.IsNotNull(lResult, 'quantidade ' + lCase.ToString + ' must be invalid');
          Assert.IsTrue(lResult.ContainsKey('quantidade'));
        end;
      finally
        lResult.Free;
      end;
    end;
  finally
    lProduto.Free;
  end;
end;

procedure TTests.NestedObjectKeysArePrefixed;
var
  lPedido: TPedido;
  lResult: TValidateResults;
begin
  lPedido := TPedido.Create;
  try
    lPedido.observacao := 'ok';
    lPedido.cliente := TUsuario.Create;
    lPedido.cliente.nome       := '';
    lPedido.cliente.idade      := 30;
    lPedido.cliente.like_cats  := 'sim';
    lPedido.cliente.salario    := 1500;

    lPedido.produto := TProduto.Create;
    lPedido.produto.preco      := 500;
    lPedido.produto.quantidade := 1;

    lResult := ValidateProperties(lPedido);
    try
      Assert.IsNotNull(lResult);
      Assert.IsTrue(lResult.ContainsKey('cliente.nome'));
      Assert.IsTrue(lResult.ContainsKey('produto.preco'));
      Assert.IsFalse(lResult.ContainsKey('observacao'));
      Assert.AreEqual(2, lResult['cliente.nome'].Count);
    finally
      lResult.Free;
    end;
  finally
    lPedido.Free;
  end;
end;

procedure TTests.NilNestedObjectIsIgnored;
var
  lPedido: TPedido;
  lResult: TValidateResults;
begin
  lPedido := TPedido.Create;
  try
    lPedido.observacao := 'ok';
    lResult := ValidateProperties(lPedido);
    try
      Assert.IsNull(lResult);
    finally
      lResult.Free;
    end;
  finally
    lPedido.Free;
  end;
end;

procedure TTests.CircularReferenceDoesNotLoop;
var
  lA, lB : TNo;
  lResult: TValidateResults;
begin
  lA := TNo.Create;
  lB := TNo.Create;
  try
    lA.nome := 'a'; lA.proximo := lB;
    lB.nome := '';  lB.proximo := lA;

    lResult := ValidateProperties(lA);
    try
      Assert.IsNotNull(lResult);
      Assert.IsTrue(lResult.ContainsKey('proximo.nome'));
    finally
      lResult.Free;
    end;
  finally
    lA.Free;
    lB.Free;
  end;
end;

procedure TTests.ArrayItemsAreValidated;
var
  lLista : TLista;
  lResult: TValidateResults;
begin
  lLista := TLista.Create;
  try
    lLista.tags   := ['', 'x'];
    lLista.notas  := [5, 11, 0];
    lLista.pesos  := [0.5, 1.5];
    lLista.opcoes := ['a', 'z'];

    lResult := ValidateProperties(lLista);
    try
      Assert.IsNotNull(lResult);

      Assert.AreEqual('[0] value cannot be empty', lResult['tags'][0]);

      Assert.Contains(lResult['notas'][0], '[1] value must be between');
      Assert.Contains(lResult['notas'][0], '[2] value must be between');
      Assert.IsFalse(lResult['notas'][0].Contains('[0]'), 'notas[0]=5 is valid');

      Assert.Contains(lResult['pesos'][0], '[1] value must be between');
      Assert.IsFalse(lResult['pesos'][0].Contains('[0]'), 'pesos[0]=0.5 is valid');

      Assert.Contains(lResult['opcoes'][0], '[1] value must be in');
    finally
      lResult.Free;
    end;
  finally
    lLista.Free;
  end;
end;

procedure TTests.ValidArraysPass;
var
  lLista : TLista;
  lResult: TValidateResults;
begin
  lLista := TLista.Create;
  try
    lLista.tags   := ['x', 'y'];
    lLista.notas  := [1, 10];
    lLista.pesos  := [0, 1];
    lLista.opcoes := ['A', 'b'];

    lResult := ValidateProperties(lLista);
    try
      Assert.IsNull(lResult);
    finally
      lResult.Free;
    end;
  finally
    lLista.Free;
  end;
end;

procedure TTests.NotEmptyRejectsEmptyArray;
var
  lLista : TLista;
  lResult: TValidateResults;
begin
  lLista := TLista.Create; // every array is nil/empty
  try
    lResult := ValidateProperties(lLista);
    try
      Assert.IsNotNull(lResult);
      Assert.AreEqual(1, lResult.Count, 'only [NotEmpty] tags must fail');
      Assert.AreEqual('array cannot be empty', lResult['tags'][0]);
    finally
      lResult.Free;
    end;
  finally
    lLista.Free;
  end;
end;

procedure TTests.EnumPropertiesAreIgnored;
var
  lLista : TLista;
  lResult: TValidateResults;
begin
  lLista := TLista.Create;
  try
    lLista.tags := ['x'];
    lLista.cor  := corVerde;

    lResult := ValidateProperties(lLista); // must not raise
    try
      Assert.IsNull(lResult);
    finally
      lResult.Free;
    end;
  finally
    lLista.Free;
  end;
end;

procedure TTests.ObjectListItemsAreValidated;
var
  lCarrinho: TCarrinho;
  lResult  : TValidateResults;
begin
  lCarrinho := TCarrinho.Create;
  try
    lCarrinho.codigos.Add('a');
    lCarrinho.AddItem('ok', 5).AddItem('', 11);

    lResult := ValidateProperties(lCarrinho);
    try
      Assert.IsNotNull(lResult);
      Assert.IsTrue(lResult.ContainsKey('itens[1].nome'));
      Assert.IsTrue(lResult.ContainsKey('itens[1].qtd'));
      Assert.IsFalse(lResult.ContainsKey('itens[0].nome'));
      Assert.IsFalse(lResult.ContainsKey('itens[0].qtd'));
      Assert.AreEqual(2, lResult.Count);
    finally
      lResult.Free;
    end;
  finally
    lCarrinho.Free;
  end;
end;

procedure TTests.ScalarListsAreValidated;
var
  lCarrinho: TCarrinho;
  lResult  : TValidateResults;
begin
  lCarrinho := TCarrinho.Create;
  try
    lCarrinho.codigos.AddRange(['a', 'z']);
    lCarrinho.valores.AddRange([5, 11]);

    lResult := ValidateProperties(lCarrinho);
    try
      Assert.IsNotNull(lResult);
      Assert.Contains(lResult['codigos'][0], '[1] value must be in');
      Assert.Contains(lResult['valores'][0], '[1] value must be between');
      Assert.IsFalse(lResult['valores'][0].Contains('[0]'), 'valores[0]=5 is valid');
    finally
      lResult.Free;
    end;
  finally
    lCarrinho.Free;
  end;
end;

procedure TTests.NotEmptyRejectsEmptyList;
var
  lCarrinho: TCarrinho;
  lResult  : TValidateResults;
begin
  lCarrinho := TCarrinho.Create; // codigos is an empty (not nil) list
  try
    lResult := ValidateProperties(lCarrinho);
    try
      Assert.IsNotNull(lResult);
      Assert.AreEqual(1, lResult.Count);
      Assert.AreEqual('array cannot be empty', lResult['codigos'][0]);
    finally
      lResult.Free;
    end;
  finally
    lCarrinho.Free;
  end;
end;

procedure TTests.NilListsAreIgnored;
var
  lCarrinho: TCarrinho;
  lResult  : TValidateResults;
begin
  lCarrinho := TCarrinho.Create;
  try
    lCarrinho.DropLists; // every list is nil

    lResult := ValidateProperties(lCarrinho); // must not raise
    try
      Assert.IsNull(lResult);
    finally
      lResult.Free;
    end;
  finally
    lCarrinho.Free;
  end;
end;

procedure TTests.ValidListsPass;
var
  lCarrinho: TCarrinho;
  lResult  : TValidateResults;
begin
  lCarrinho := TCarrinho.Create;
  try
    lCarrinho.codigos.AddRange(['a', 'B']);
    lCarrinho.valores.AddRange([1, 10]);
    lCarrinho.AddItem('x', 1).AddItem('y', 10);

    lResult := ValidateProperties(lCarrinho);
    try
      Assert.IsNull(lResult);
    finally
      lResult.Free;
    end;
  finally
    lCarrinho.Free;
  end;
end;

procedure TTests.StringLengthAttribute;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    Assert.AreEqual('', AllErrorKeys(lC), 'baseline must be valid');

    lC.codigo := 'ab';
    Assert.Contains(ErrorOf(lC, 'codigo'), 'length must be between 3 and 5');
    lC.codigo := 'abcdef';
    Assert.Contains(ErrorOf(lC, 'codigo'), 'length must be between 3 and 5');
    lC.codigo := 'abcde';
    Assert.AreEqual('', ErrorOf(lC, 'codigo'));
  finally
    lC.Free;
  end;
end;

procedure TTests.MaxLengthAttribute;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    lC.sigla := 'abcde';
    Assert.Contains(ErrorOf(lC, 'sigla'), 'length must be at most 4');
    lC.sigla := 'abcd';
    Assert.AreEqual('', ErrorOf(lC, 'sigla'));
    lC.sigla := '';
    Assert.AreEqual('', ErrorOf(lC, 'sigla'));
  finally
    lC.Free;
  end;
end;

procedure TTests.RegexAttribute;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    lC.cep := '1234';
    Assert.Contains(ErrorOf(lC, 'cep'), 'does not match');
    lC.cep := '12a';
    Assert.Contains(ErrorOf(lC, 'cep'), 'does not match');
    lC.cep := ''; // empty is accepted
    Assert.AreEqual('', ErrorOf(lC, 'cep'));

    lC.cpf := 'zzz';
    Assert.AreEqual('cpf invalido', ErrorOf(lC, 'cpf')); // custom message
  finally
    lC.Free;
  end;
end;

procedure TTests.EmailAttribute;
var
  lC: TCadastro;
  lValid, lInvalid: String;
begin
  lC := NewCadastro;
  try
    for lValid in TArray<String>.Create('a@b.com', 'first.last+tag@sub.example.com.br', 'x_y-z@d-e.org') do
    begin
      lC.email := lValid;
      Assert.AreEqual('', ErrorOf(lC, 'email'), lValid + ' must be valid');
    end;

    for lInvalid in TArray<String>.Create('abc', 'a@b', '@b.com', 'a@.com', 'a b@c.com', 'a@b.c') do
    begin
      lC.email := lInvalid;
      Assert.Contains(ErrorOf(lC, 'email'), 'valid e-mail', lInvalid + ' must be invalid');
    end;

    lC.email := ''; // empty is accepted
    Assert.AreEqual('', ErrorOf(lC, 'email'));
  finally
    lC.Free;
  end;
end;

procedure TTests.MinAndMaxAttributes;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    lC.idade := 17;
    Assert.Contains(ErrorOf(lC, 'idade'), 'at least 18');
    lC.idade := 18;
    Assert.AreEqual('', ErrorOf(lC, 'idade'));
    lC.idade := 65;
    Assert.AreEqual('', ErrorOf(lC, 'idade'));
    lC.idade := 66;
    Assert.Contains(ErrorOf(lC, 'idade'), 'at most 65');

    lC.desconto := 0.4;
    Assert.Contains(ErrorOf(lC, 'desconto'), 'at least');
    lC.desconto := 0.5;
    Assert.AreEqual('', ErrorOf(lC, 'desconto'));
    lC.desconto := 1.1;
    Assert.Contains(ErrorOf(lC, 'desconto'), 'at most');

    // Min(0.5) on an integer: 0 fails, 1 passes
    lC.lote := 0;
    Assert.Contains(ErrorOf(lC, 'lote'), 'at least');
    lC.lote := 1;
    Assert.AreEqual('', ErrorOf(lC, 'lote'));
  finally
    lC.Free;
  end;
end;

procedure TTests.MustBeInTrimsAndAcceptsIntegers;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    lC.nivel := 2;
    Assert.AreEqual('', ErrorOf(lC, 'nivel'));
    lC.nivel := 3;
    Assert.AreEqual('', ErrorOf(lC, 'nivel'));
    lC.nivel := 4;
    Assert.AreEqual('value must be in [1,2,3]', ErrorOf(lC, 'nivel'));
  finally
    lC.Free;
  end;
end;

procedure TTests.MustBeInCanBeCaseSensitive;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    lC.flag := 'NAO';
    Assert.AreEqual('', ErrorOf(lC, 'flag'));
    lC.flag := 'nao';
    Assert.Contains(ErrorOf(lC, 'flag'), 'value must be in');
  finally
    lC.Free;
  end;
end;

procedure TTests.ErrorKeyIsTheJSONName;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    lC.nome := '';
    Assert.AreEqual('value cannot be empty', ErrorOf(lC, 'nome_completo'));
    Assert.AreEqual('', ErrorOf(lC, 'nome'), 'the Delphi name must not be used');
  finally
    lC.Free;
  end;
end;

procedure TTests.NestedKeysUseTheJSONName;
var
  lW: TWrapper;
begin
  lW := TWrapper.Create;
  try
    lW.item := NewItem('', 5);
    lW.itens.Add(NewItem('ok', 5));
    lW.itens.Add(NewItem('', 5));

    Assert.AreEqual('value cannot be empty', ErrorOf(lW, 'dados_item.nome'));
    Assert.AreEqual('value cannot be empty', ErrorOf(lW, 'lista_itens[1].nome'));
    Assert.AreEqual('', ErrorOf(lW, 'lista_itens[0].nome'));
  finally
    lW.Free;
  end;
end;

procedure TTests.BooleanDateAndSetAreIgnored;
var
  lC: TCadastro;
begin
  lC := NewCadastro;
  try
    lC.ativo := False;       // [Min(1)] on Boolean
    lC.data  := 0;           // [Min(1)] on TDateTime
    lC.cores := [];          // [NotEmpty] on a set
    Assert.AreEqual('', AllErrorKeys(lC)); // must not raise
  finally
    lC.Free;
  end;
end;

procedure TTests.StaticArrayIsValidated;
var
  lC    : TCadastro;
  lFixos: TFixos;
begin
  lC := NewCadastro;
  try
    lFixos[0] := 1; lFixos[1] := 9; lFixos[2] := 0;
    lC.fixos := lFixos;

    Assert.Contains(ErrorOf(lC, 'fixos'), '[1] value must be between');
    Assert.Contains(ErrorOf(lC, 'fixos'), '[2] value must be between');
    Assert.IsFalse(ErrorOf(lC, 'fixos').Contains('[0]'));
  finally
    lC.Free;
  end;
end;

procedure TTests.ArrayOfObjectsIsValidated;
var
  lW: TWrapper;
begin
  lW := TWrapper.Create;
  try
    lW.arr := [NewItem('ok', 5), NewItem('', 11)];

    Assert.AreEqual('value cannot be empty', ErrorOf(lW, 'arr[1].nome'));
    Assert.Contains(ErrorOf(lW, 'arr[1].qtd'), 'value must be between');
    Assert.AreEqual('', ErrorOf(lW, 'arr[0].nome'));
  finally
    lW.Free;
  end;
end;

procedure TTests.CustomValidatorOnString;
var
  lP: TPedidoCustom;
begin
  lP := TPedidoCustom.Create;
  try
    lP.quantidade := 10;

    lP.codigo := 'PED-1';
    Assert.AreEqual('', AllErrorKeys(lP));

    lP.codigo := 'XYZ-1';
    Assert.AreEqual('value must start with "PED-"', ErrorOf(lP, 'codigo'));
  finally
    lP.Free;
  end;
end;

procedure TTests.CustomValidatorOnIntegerAndArray;
var
  lP: TPedidoCustom;
begin
  lP := TPedidoCustom.Create;
  try
    lP.codigo := 'PED-1';

    lP.quantidade := 7;
    Assert.AreEqual('value must be a multiple of 5', ErrorOf(lP, 'quantidade'));

    lP.quantidade := 10;
    lP.lotes := [5, 6, 10, 11];
    Assert.AreEqual(
      '[1] value must be a multiple of 5; [3] value must be a multiple of 5',
      ErrorOf(lP, 'lotes'));
  finally
    lP.Free;
  end;
end;

procedure TTests.CustomValidatorWorksFromJson;
var
  lPedido: Parser<TPedidoCustom>;
  lResult: TValidateResults;
begin
  lPedido := '{"codigo": "X-1", "quantidade": 3, "lotes": [5, 7]}';
  lResult := lPedido.ValidateFields;
  try
    Assert.IsNotNull(lResult);
    Assert.IsTrue(lResult.ContainsKey('codigo'));
    Assert.IsTrue(lResult.ContainsKey('quantidade'));
    Assert.IsTrue(lResult.ContainsKey('lotes'));
  finally
    lResult.Free;
    lPedido.Free;
  end;
end;

procedure TTests.CustomValidatorOnObject;
var
  lA: TAgenda;
begin
  lA := TAgenda.Create;
  try
    lA.cor  := corVerde;
    lA.data := Now + 10;

    Assert.AreEqual('value is required', ErrorOf(lA, 'cliente'));

    lA.cliente := TUsuario.Create;
    Assert.AreEqual('', ErrorOf(lA, 'cliente'));
  finally
    lA.Free;
  end;
end;

procedure TTests.CustomValidatorOnEnum;
var
  lA: TAgenda;
begin
  lA := TAgenda.Create;
  try
    lA.data := Now + 10;

    lA.cor := corAzul;
    Assert.AreEqual('choose an option', ErrorOf(lA, 'cor'));

    lA.cor := corVerde;
    Assert.AreEqual('', ErrorOf(lA, 'cor'));
  finally
    lA.Free;
  end;
end;

procedure TTests.CustomValidatorOnDate;
var
  lA: TAgenda;
begin
  lA := TAgenda.Create;
  try
    lA.data := Now - 1;
    Assert.AreEqual('date must be in the future', ErrorOf(lA, 'data'));

    lA.data := Now + 1;
    Assert.AreEqual('', ErrorOf(lA, 'data'));
  finally
    lA.Free;
  end;
end;

procedure TTests.CustomValidatorOnBoolean;
var
  lA: TAgenda;
begin
  lA := TAgenda.Create;
  try
    lA.aceite := False;
    Assert.AreEqual('must be accepted', ErrorOf(lA, 'aceite'));

    lA.aceite := True;
    Assert.AreEqual('', ErrorOf(lA, 'aceite'));
  finally
    lA.Free;
  end;
end;

procedure TTests.CustomCountValidator;
var
  lM: TMochila;
begin
  lM := TMochila.Create;
  try
    lM.objs.Add(NewItem('x', 1));

    lM.nomes := ['xa', 'xb'];
    Assert.AreEqual('', AllErrorKeys(lM));

    // the count rule and the item rules are reported together
    lM.nomes := ['xa', 'b', 'xc'];
    Assert.AreEqual('at most 2 items; [1] value must start with "x"', ErrorOf(lM, 'nomes'));

    lM.nomes := ['xa'];
    lM.objs.Add(NewItem('x', 1));
    lM.objs.Add(NewItem('x', 1));
    Assert.AreEqual('at most 2 items', ErrorOf(lM, 'objs'));
  finally
    lM.Free;
  end;
end;

procedure TTests.NotEmptyAppliesToObjectLists;
var
  lM: TMochila;
begin
  lM := TMochila.Create;
  try
    lM.nomes := ['xa'];
    Assert.AreEqual('array cannot be empty', ErrorOf(lM, 'objs'));
  finally
    lM.Free;
  end;
end;

procedure TTests.ValidatorsCanBeTestedDirectly;
var
  lStarts  : StartsWith;
  lMultiple: MultipleOf;
  lMaxItems: MaxItems;
begin
  lStarts := StartsWith.Create('PED-');
  lMultiple := MultipleOf.Create(5);
  lMaxItems := MaxItems.Create(2);
  try
    Assert.AreEqual('', lStarts.ValidateString('PED-1'));
    Assert.AreEqual('value must start with "PED-"', lStarts.ValidateString('X'));

    Assert.AreEqual('', lMultiple.ValidateInteger(10));
    Assert.AreEqual('value must be a multiple of 5', lMultiple.ValidateInteger(7));

    Assert.AreEqual('', lMaxItems.ValidateCount(2));
    Assert.AreEqual('at most 2 items', lMaxItems.ValidateCount(3));

    // types that were not overridden are always valid
    Assert.AreEqual('', lStarts.ValidateInteger(1));
    Assert.AreEqual('', lMultiple.ValidateString('x'));
  finally
    lStarts.Free;
    lMultiple.Free;
    lMaxItems.Free;
  end;
end;

procedure TTests.MinAndMaxDoNotCollideWithSystemMath;
var
  lMin, lMax: Integer;
begin
  // System.Math is listed before Lims.Validate.Attributes in the interface uses:
  // these calls would not compile if the attributes were named Min/Max
  lMin := Min(1, 2);
  lMax := Max(1, 2);
  Assert.AreEqual(1, lMin);
  Assert.AreEqual(2, lMax);
end;

procedure TTests.UnsupportedTypeRaises;
var
  lR: TComRecord;
begin
  lR := TComRecord.Create;
  try
    Assert.WillRaise(
      procedure
      begin
        ValidateProperties(lR).Free;
      end,
      Exception);
  finally
    lR.Free;
  end;
end;

procedure TTests.CrossFieldRuleFails;
var
  lC: TCadastroSenha;
begin
  lC := NewCadastroSenha('a', 'b', 1, 5);
  try
    Assert.AreEqual('must match senha', ErrorOf(lC, 'confirmacao'));
    Assert.AreEqual('confirmacao', AllErrorKeys(lC), 'only the broken rule must appear');
  finally
    lC.Free;
  end;
end;

procedure TTests.CrossFieldRulePasses;
var
  lC: TCadastroSenha;
begin
  lC := NewCadastroSenha('a', 'a', 1, 5);
  try
    Assert.AreEqual('', AllErrorKeys(lC));
  finally
    lC.Free;
  end;
end;

procedure TTests.CrossFieldAndAttributeErrorsMerge;
var
  lC: TCadastroSenha;
begin
  // [NotEmpty] on senha fails AND the object-level rule runs anyway;
  // [Min(0)] and the object-level rule both report on "fim"
  lC := NewCadastroSenha('', 'x', 1, -5);
  try
    Assert.AreEqual('value cannot be empty', ErrorOf(lC, 'senha'));
    Assert.AreEqual('must match senha', ErrorOf(lC, 'confirmacao'));
    Assert.AreEqual('value must be at least 0; must be after inicio', ErrorOf(lC, 'fim'));
  finally
    lC.Free;
  end;
end;

procedure TTests.CrossFieldRuleOnNestedObjects;
var
  lL: TLoteCadastros;
begin
  lL := TLoteCadastros.Create;
  try
    lL.principal := NewCadastroSenha('a', 'b', 1, 5);
    lL.outros.Add(NewCadastroSenha('a', 'a', 1, 5));
    lL.outros.Add(NewCadastroSenha('a', 'z', 9, 5));

    Assert.AreEqual('must match senha', ErrorOf(lL, 'principal.confirmacao'));
    Assert.AreEqual('', ErrorOf(lL, 'outros[0].confirmacao'));
    Assert.AreEqual('must match senha', ErrorOf(lL, 'outros[1].confirmacao'));
    Assert.AreEqual('must be after inicio', ErrorOf(lL, 'outros[1].fim'));
  finally
    lL.Free;
  end;
end;

procedure TTests.CrossFieldRuleFromJson;
var
  lC     : Parser<TCadastroSenha>;
  lResult: TValidateResults;
begin
  lC := '{"senha": "a", "confirmacao": "b", "inicio": 1, "fim": 2}';
  lResult := lC.ValidateFields;
  try
    Assert.IsNotNull(lResult);
    Assert.AreEqual(1, lResult.Count);
    Assert.AreEqual('must match senha', lResult['confirmacao'][0]);
  finally
    lResult.Free;
    lC.Free;
  end;
end;

procedure TTests.RaisedValidationErrorBecomesTheMessage;
var
  lD: TDocs;
begin
  lD := TDocs.Create;
  try
    lD.doc := 'abc';
    Assert.AreEqual('only digits', ErrorOf(lD, 'doc'));

    lD.doc := '123';
    Assert.AreEqual('', ErrorOf(lD, 'doc'));
  finally
    lD.Free;
  end;
end;

procedure TTests.RaisedValidationErrorOnArrayItemsAndCount;
var
  lD: TDocs;
begin
  lD := TDocs.Create;
  try
    // the exception of one item does not stop the next items
    lD.codigos := ['1', 'x', '3', 'y'];
    Assert.AreEqual('[1] only digits; [3] only digits; at most 2 items', ErrorOf(lD, 'codigos'));

    lD.codigos := ['1', '2'];
    Assert.AreEqual('', ErrorOf(lD, 'codigos'));
  finally
    lD.Free;
  end;
end;

procedure TTests.RaisedValidationErrorWithoutMessageUsesDefault;
var
  lD: TDocs;
begin
  lD := TDocs.Create;
  try
    Assert.AreEqual('invalid value', ErrorOf(lD, 'outro'));
  finally
    lD.Free;
  end;
end;

procedure TTests.OtherExceptionsPropagate;
var
  lB: TComBug;
begin
  lB := TComBug.Create;
  try
    // a bug in a validator is not an invalid value: it must not be swallowed
    Assert.WillRaise(
      procedure
      begin
        ValidateProperties(lB).Free;
      end,
      EArgumentException);
  finally
    lB.Free;
  end;
end;

procedure TTests.DirectCallRaisesValidationError;
var
  lV: OnlyDigits;
begin
  lV := OnlyDigits.Create;
  try
    // outside the framework the exception reaches the caller
    Assert.WillRaise(
      procedure
      begin
        lV.ValidateString('x');
      end,
      EValidationError);
  finally
    lV.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTests);
end.
