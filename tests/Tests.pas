unit Tests;

interface
uses
  DUnitX.TestFramework,
  System.Generics.Collections,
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
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
  end;

  /// <summary>Integer must be a multiple of the given factor.</summary>
  MultipleOf = class(TCustomAttributeValidation)
  private
    FFactor: Int64;
  public
    constructor Create(AFactor: Int64);
    function Check(AFieldName: String; AValue: Integer): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Int64): TValidateResult; overload; override;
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

  [TestFixture]
  TTests = class(TObject)
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure Test1;
    [Test]
    procedure Test2;
    [Test]
    procedure BetweenIntegerLimitsOnFloat;
    [Test]
    procedure BetweenFloatLimitsOnInteger;
    [Test]
    procedure NestedObjectKeysArePrefixed;
    [Test]
    procedure NilNestedObjectIsIgnored;
    [Test]
    procedure CircularReferenceDoesNotLoop;
    [Test]
    procedure ArrayItemsAreValidated;
    [Test]
    procedure ValidArraysPass;
    [Test]
    procedure NotEmptyRejectsEmptyArray;
    [Test]
    procedure EnumPropertiesAreIgnored;
    [Test]
    procedure ObjectListItemsAreValidated;
    [Test]
    procedure ScalarListsAreValidated;
    [Test]
    procedure NotEmptyRejectsEmptyList;
    [Test]
    procedure NilListsAreIgnored;
    [Test]
    procedure ValidListsPass;
    [Test]
    procedure StringLengthAttribute;
    [Test]
    procedure MaxLengthAttribute;
    [Test]
    procedure RegexAttribute;
    [Test]
    procedure EmailAttribute;
    [Test]
    procedure MinAndMaxAttributes;
    [Test]
    procedure MustBeInTrimsAndAcceptsIntegers;
    [Test]
    procedure MustBeInCanBeCaseSensitive;
    [Test]
    procedure ErrorKeyIsTheJSONName;
    [Test]
    procedure NestedKeysUseTheJSONName;
    [Test]
    procedure BooleanDateAndSetAreIgnored;
    [Test]
    procedure StaticArrayIsValidated;
    [Test]
    procedure ArrayOfObjectsIsValidated;
    [Test]
    procedure CustomValidatorOnString;
    [Test]
    procedure CustomValidatorOnIntegerAndArray;
    [Test]
    procedure CustomValidatorWorksFromJson;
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

function StartsWith.Check(AFieldName: String; AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult); // valid

  if not AValue.StartsWith(FPrefix) then
    Result := TValidateResult.Create(AFieldName,
      Format('value must start with "%s"', [FPrefix]));
end;

{ MultipleOf }

constructor MultipleOf.Create(AFactor: Int64);
begin
  FFactor := AFactor;
end;

function MultipleOf.Check(AFieldName: String; AValue: Integer): TValidateResult;
begin
  Result := Self.Check(AFieldName, Int64(AValue));
end;

function MultipleOf.Check(AFieldName: String; AValue: Int64): TValidateResult;
begin
  Result := Default(TValidateResult); // valid

  if AValue mod FFactor <> 0 then
    Result := TValidateResult.Create(AFieldName,
      Format('value must be a multiple of %d', [FFactor]));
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
    Assert.Contains(lResult['like_cats'][0], 'Value must be in');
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

      Assert.Contains(lResult['opcoes'][0], '[1] Value must be in');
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
      Assert.Contains(lResult['codigos'][0], '[1] Value must be in');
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
    Assert.AreEqual('Value must be in [1,2,3]', ErrorOf(lC, 'nivel'));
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
    Assert.Contains(ErrorOf(lC, 'flag'), 'Value must be in');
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

initialization
  TDUnitX.RegisterTestFixture(TTests);
end.
