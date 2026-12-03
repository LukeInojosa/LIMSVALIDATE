unit Tests;

interface
uses
  DUnitX.TestFramework,
  TypesLims,
  TypesAttributesLims;

type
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
  end;

implementation

uses
  System.Generics.Collections, System.SysUtils;

{ TPedido }

destructor TPedido.Destroy;
begin
  Fcliente.Free;
  Fproduto.Free;
  inherited;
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

initialization
  TDUnitX.RegisterTestFixture(TTests);
end.
