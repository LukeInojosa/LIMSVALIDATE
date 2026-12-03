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
  end;

implementation

uses
  System.Generics.Collections, System.SysUtils;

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
    Assert.IsNotNull(lResult);
    Assert.AreEqual(0, lResult.Count);
    Assert.AreEqual(24, lUsuario.data.idade);
  finally
    lResult.Free;
    lUsuario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTests);
end.
