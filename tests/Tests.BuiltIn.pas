unit Tests.BuiltIn;

interface

uses
  DUnitX.TestFramework, System.SysUtils, Lims.Validate.Attributes, Lims.Validate.Parser;

type
  TCadastroApi = class
  private
    Fnome: string;
    Fsite: string;
    Fitens: TArray<Integer>;
  public
    [MinLength(3)]
    property nome: string read Fnome write Fnome;

    [Url]
    property site: string read Fsite write Fsite;

    [MinItems(2)]
    [Positive]
    property itens: TArray<Integer> read Fitens write Fitens;
  end;

  TComMensagens = class
  private
    Fnome: string;
    Fidade: Integer;
    Fcodigo: string;
    Fnotas: TArray<Integer>;
    Fopcao: string;
    Fcpf: string;
  public
    [NotEmpty('informe o nome')]
    property nome: string read Fnome write Fnome;

    [Between(18, 100, 'idade fora do permitido')]
    property idade: Integer read Fidade write Fidade;

    [Regex('^[A-Z]{3}$', 'codigo invalido')]
    property codigo: string read Fcodigo write Fcodigo;

    [ItemCount(1, 2, 'quantidade de notas invalida')]
    [Max(10, 'nota maior que 10')]
    property notas: TArray<Integer> read Fnotas write Fnotas;

    [MustBeIn('a,b', ',', False, 'opcao invalida')]
    property opcao: string read Fopcao write Fopcao;

    [Cpf('cpf invalido')]
    property cpf: string read Fcpf write Fcpf;
  end;

  /// <summary>
  ///   Tests of the validators that come with the library (MinLength, Positive, MinItems, ItemCount,
  ///   Required, AssertTrue, Past, Future, Url, Uuid, IPv4, Numeric, Alphanumeric, Cpf, Cnpj).
  ///   Each one is called directly: '' means valid, anything else is the error message.
  /// </summary>
  [TestFixture]
  TBuiltInTests = class(TObject)
  public
    /// <summary>MinLength(3): 'ab' fails, 'abc' passes.</summary>
    [Test]
    procedure MinLengthChecksLength;
    /// <summary>Positive: zero and negatives fail for integers and floats.</summary>
    [Test]
    procedure PositiveRejectsZeroAndNegative;
    /// <summary>MinItems / ItemCount check the number of items.</summary>
    [Test]
    procedure ItemCountRules;
    /// <summary>Required rejects an empty TValue and a nil object; accepts an object.</summary>
    [Test]
    procedure RequiredRejectsNil;
    /// <summary>AssertTrue accepts only True.</summary>
    [Test]
    procedure AssertTrueAcceptsOnlyTrue;
    /// <summary>Past and Future compare against Now.</summary>
    [Test]
    procedure PastAndFuture;
    /// <summary>Url accepts http/https URLs only; empty is accepted.</summary>
    [Test]
    procedure UrlFormat;
    /// <summary>Uuid accepts the 8-4-4-4-12 format.</summary>
    [Test]
    procedure UuidFormat;
    /// <summary>IPv4 accepts 0-255 octets only.</summary>
    [Test]
    procedure IPv4Format;
    /// <summary>Numeric and Alphanumeric character sets.</summary>
    [Test]
    procedure NumericAndAlphanumeric;
    /// <summary>Cpf: valid with and without mask; wrong digit, repeated digits and bad length fail.</summary>
    [Test]
    procedure CpfRules;
    /// <summary>Cnpj: numeric and alphanumeric; wrong digit and repeated digits fail.</summary>
    [Test]
    procedure CnpjRules;
    /// <summary>The new validators work through Parser&lt;T&gt; on a field, with array items.</summary>
    [Test]
    procedure WorksThroughParser;
    /// <summary>
    ///   A custom message replaces the default one on every kind of attribute (NotEmpty, Between, Regex,
    ///   MustBeIn, Cpf), on the array rule and on each array item.
    /// </summary>
    [Test]
    procedure CustomMessageReplacesDefault;
    /// <summary>
    ///   A valid value produces no error even when a custom message is set.
    /// </summary>
    [Test]
    procedure CustomMessageNotUsedWhenValid;
  end;

implementation

uses
  System.Rtti;

procedure TBuiltInTests.MinLengthChecksLength;
var
  lValidator: MinLength;
begin
  lValidator := MinLength.Create(3);
  try
    Assert.AreEqual('length must be at least 3', lValidator.ValidateString('ab'));
    Assert.AreEqual('', lValidator.ValidateString('abc'));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.PositiveRejectsZeroAndNegative;
var
  lValidator: Positive;
begin
  lValidator := Positive.Create;
  try
    Assert.AreEqual('value must be positive', lValidator.ValidateInteger(0));
    Assert.AreEqual('value must be positive', lValidator.ValidateInteger(-1));
    Assert.AreEqual('', lValidator.ValidateInteger(1));
    Assert.AreEqual('value must be positive', lValidator.ValidateFloat(0));
    Assert.AreEqual('', lValidator.ValidateFloat(0.01));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.ItemCountRules;
var
  lMin  : MinItems;
  lRange: ItemCount;
begin
  lMin   := MinItems.Create(2);
  lRange := ItemCount.Create(1, 3);
  try
    Assert.AreEqual('at least 2 items', lMin.ValidateCount(1));
    Assert.AreEqual('', lMin.ValidateCount(2));
    Assert.AreEqual('items must be between 1 and 3', lRange.ValidateCount(0));
    Assert.AreEqual('', lRange.ValidateCount(3));
    Assert.AreEqual('items must be between 1 and 3', lRange.ValidateCount(4));
  finally
    lMin.Free;
    lRange.Free;
  end;
end;

procedure TBuiltInTests.RequiredRejectsNil;
var
  lValidator: Required;
  lObject   : TObject;
begin
  lValidator := Required.Create;
  lObject    := TObject.Create;
  try
    Assert.AreEqual('value is required', lValidator.ValidateValue(TValue.Empty));
    Assert.AreEqual('value is required', lValidator.ValidateValue(TValue.From<TObject>(nil)));
    Assert.AreEqual('', lValidator.ValidateValue(TValue.From<TObject>(lObject)));
  finally
    lObject.Free;
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.AssertTrueAcceptsOnlyTrue;
var
  lValidator: AssertTrue;
begin
  lValidator := AssertTrue.Create;
  try
    Assert.AreEqual('value must be true', lValidator.ValidateBoolean(False));
    Assert.AreEqual('', lValidator.ValidateBoolean(True));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.PastAndFuture;
var
  lPast  : Past;
  lFuture: Future;
begin
  lPast   := Past.Create;
  lFuture := Future.Create;
  try
    Assert.AreEqual('', lPast.ValidateDateTime(Now - 1));
    Assert.AreEqual('date must be in the past', lPast.ValidateDateTime(Now + 1));
    Assert.AreEqual('', lFuture.ValidateDateTime(Now + 1));
    Assert.AreEqual('date must be in the future', lFuture.ValidateDateTime(Now - 1));
  finally
    lPast.Free;
    lFuture.Free;
  end;
end;

procedure TBuiltInTests.UrlFormat;
var
  lValidator: Url;
begin
  lValidator := Url.Create;
  try
    Assert.AreEqual('', lValidator.ValidateString(''));
    Assert.AreEqual('', lValidator.ValidateString('https://example.com/a?b=1#c'));
    Assert.AreEqual('', lValidator.ValidateString('HTTP://localhost:8080'));
    Assert.AreNotEqual('', lValidator.ValidateString('example.com'));
    Assert.AreNotEqual('', lValidator.ValidateString('ftp://example.com'));
    Assert.AreNotEqual('', lValidator.ValidateString('https://exa mple.com'));
    Assert.AreNotEqual('', lValidator.ValidateString('https://'));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.UuidFormat;
var
  lValidator: Uuid;
begin
  lValidator := Uuid.Create;
  try
    Assert.AreEqual('', lValidator.ValidateString(''));
    Assert.AreEqual('', lValidator.ValidateString('123e4567-e89b-12d3-a456-426614174000'));
    Assert.AreNotEqual('', lValidator.ValidateString('{123e4567-e89b-12d3-a456-426614174000}'));
    Assert.AreNotEqual('', lValidator.ValidateString('123e4567e89b12d3a456426614174000'));
    Assert.AreNotEqual('', lValidator.ValidateString('zzze4567-e89b-12d3-a456-426614174000'));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.IPv4Format;
var
  lValidator: IPv4;
begin
  lValidator := IPv4.Create;
  try
    Assert.AreEqual('', lValidator.ValidateString(''));
    Assert.AreEqual('', lValidator.ValidateString('192.168.0.1'));
    Assert.AreEqual('', lValidator.ValidateString('0.0.0.0'));
    Assert.AreEqual('', lValidator.ValidateString('255.255.255.255'));
    Assert.AreNotEqual('', lValidator.ValidateString('256.1.1.1'));
    Assert.AreNotEqual('', lValidator.ValidateString('1.2.3'));
    Assert.AreNotEqual('', lValidator.ValidateString('1.2.3.4.5'));
    Assert.AreNotEqual('', lValidator.ValidateString('a.b.c.d'));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.NumericAndAlphanumeric;
var
  lNumeric     : Numeric;
  lAlphanumeric: Alphanumeric;
begin
  lNumeric      := Numeric.Create;
  lAlphanumeric := Alphanumeric.Create;
  try
    Assert.AreEqual('', lNumeric.ValidateString(''));
    Assert.AreEqual('', lNumeric.ValidateString('0123456789'));
    Assert.AreNotEqual('', lNumeric.ValidateString('12a'));
    Assert.AreNotEqual('', lNumeric.ValidateString('1 2'));

    Assert.AreEqual('', lAlphanumeric.ValidateString(''));
    Assert.AreEqual('', lAlphanumeric.ValidateString('Abc123'));
    Assert.AreNotEqual('', lAlphanumeric.ValidateString('abc-123'));
    Assert.AreNotEqual('', lAlphanumeric.ValidateString('abc 123'));
  finally
    lNumeric.Free;
    lAlphanumeric.Free;
  end;
end;

procedure TBuiltInTests.CpfRules;
var
  lValidator: Cpf;
begin
  lValidator := Cpf.Create;
  try
    Assert.AreEqual('', lValidator.ValidateString(''));
    Assert.AreEqual('', lValidator.ValidateString('529.982.247-25'));
    Assert.AreEqual('', lValidator.ValidateString('52998224725'));
    Assert.AreEqual('value must be a valid CPF', lValidator.ValidateString('529.982.247-24'));
    Assert.AreEqual('value must be a valid CPF', lValidator.ValidateString('111.111.111-11'));
    Assert.AreEqual('value must be a valid CPF', lValidator.ValidateString('5299822472'));
    Assert.AreEqual('value must be a valid CPF', lValidator.ValidateString('529982247255'));
    Assert.AreEqual('value must be a valid CPF', lValidator.ValidateString('abcdefghijk'));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.CnpjRules;
var
  lValidator: Cnpj;
begin
  lValidator := Cnpj.Create;
  try
    Assert.AreEqual('', lValidator.ValidateString(''));
    Assert.AreEqual('', lValidator.ValidateString('11.222.333/0001-81'));
    Assert.AreEqual('', lValidator.ValidateString('11222333000181'));
    // alphanumeric CNPJ (example of the Receita Federal)
    Assert.AreEqual('', lValidator.ValidateString('12.ABC.345/01DE-35'));
    Assert.AreEqual('', lValidator.ValidateString('12abc34501de35'));
    Assert.AreEqual('value must be a valid CNPJ', lValidator.ValidateString('11.222.333/0001-82'));
    Assert.AreEqual('value must be a valid CNPJ', lValidator.ValidateString('00000000000000'));
    Assert.AreEqual('value must be a valid CNPJ', lValidator.ValidateString('1122233300018'));
    // check digits must be numeric
    Assert.AreEqual('value must be a valid CNPJ', lValidator.ValidateString('11222333000A81'));
  finally
    lValidator.Free;
  end;
end;

procedure TBuiltInTests.WorksThroughParser;
var
  lParser: Parser<TCadastroApi>;
  lErros : TValidateResults;
begin
  lParser := '{"nome": "ab", "site": "example.com", "itens": [1, 0]}';
  lErros  := lParser.ValidateFields;
  try
    Assert.IsNotNull(lErros);
    Assert.AreEqual('length must be at least 3', lErros['nome'][0]);
    Assert.AreEqual('value must be a valid URL (http or https)', lErros['site'][0]);
    Assert.AreEqual('[1] value must be positive', lErros['itens'][0]);
  finally
    lErros.Free;
    lParser.Free;
  end;
end;

procedure TBuiltInTests.CustomMessageReplacesDefault;
var
  lParser: Parser<TComMensagens>;
  lErros : TValidateResults;
begin
  lParser := '{"nome": "", "idade": 5, "codigo": "x", "notas": [1, 20, 3], "opcao": "z", "cpf": "1"}';
  lErros  := lParser.ValidateFields;
  try
    Assert.IsNotNull(lErros);
    Assert.AreEqual('informe o nome', lErros['nome'][0]);
    Assert.AreEqual('idade fora do permitido', lErros['idade'][0]);
    Assert.AreEqual('codigo invalido', lErros['codigo'][0]);
    Assert.AreEqual('opcao invalida', lErros['opcao'][0]);
    Assert.AreEqual('cpf invalido', lErros['cpf'][0]);
    // two attributes on the same field: one message each (array rule, then the invalid item)
    Assert.AreEqual(2, lErros['notas'].Count);
    Assert.AreEqual('quantidade de notas invalida', lErros['notas'][0]);
    Assert.AreEqual('[1] nota maior que 10', lErros['notas'][1]);
  finally
    lErros.Free;
    lParser.Free;
  end;
end;

procedure TBuiltInTests.CustomMessageNotUsedWhenValid;
var
  lParser: Parser<TComMensagens>;
  lErros : TValidateResults;
begin
  lParser := '{"nome": "Ana", "idade": 30, "codigo": "ABC", "notas": [1], "opcao": "A", "cpf": "529.982.247-25"}';
  lErros  := lParser.ValidateFields;
  try
    Assert.IsNull(lErros);
  finally
    lErros.Free;
    lParser.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TBuiltInTests);

end.
