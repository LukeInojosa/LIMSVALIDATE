# LIMSVALIDATE

Validação declarativa de campos para Delphi, baseada em atributos e integrada ao
[GBJSON](https://github.com/willder-root/GBJSON). Você marca as propriedades de uma classe com atributos
(`[NotEmpty]`, `[Between(18,100)]`...), converte um JSON para a classe e recebe de volta os erros agrupados por campo.

O foco do projeto é ser **fácil de estender**: criar um validador novo é herdar de uma classe e escrever uma função
que devolve a mensagem de erro.

- [Instalação](#instalação)
- [Uso rápido](#uso-rápido)
- [Atributos disponíveis](#atributos-disponíveis)
- [Mensagem de erro personalizada](#mensagem-de-erro-personalizada)
- [Formato dos erros](#formato-dos-erros)
- [Tipos suportados](#tipos-suportados)
- [Criando seu próprio validador](#criando-seu-próprio-validador)
- [Regras entre campos](#regras-entre-campos-ivalidatable)
- [Rodando os testes](#rodando-os-testes)

## Instalação

Com o [Boss](https://github.com/HashLoad/boss):

```
boss install https://github.com/LukeInojosa/LIMSVALIDATE.git
```

Nas suas units:

```pascal
uses
  Lims.Validate.Attributes,  // os atributos e TCustomAttributeValidation
  Lims.Validate.Parser;      // Parser<T> e ValidateProperties
```

## Uso rápido

```pascal
type
  TUsuario = class
  private
    Fnome: string;
    Fidade: Integer;
  public
    [NotEmpty]
    [StringLength(5, 50)]
    property nome: string read Fnome write Fnome;

    [Min(18)]
    property idade: Integer read Fidade write Fidade;
  end;

procedure Exemplo;
var
  lUsuario: Parser<TUsuario>;
  lErros  : TValidateResults;
begin
  // conversão implícita de String (ou TJSONObject) para o objeto
  lUsuario := '{"nome": "", "idade": 10}';

  lErros := lUsuario.ValidateFields;   // nil quando tudo é válido
  try
    if Assigned(lErros) then
      // lErros['nome']  -> ['value cannot be empty', 'length must be between 5 and 50']
      // lErros['idade'] -> ['value must be at least 18']
      ;

    // o objeto convertido está em lUsuario.data
  finally
    lErros.Free;      // quem chama é o dono do resultado (Free em nil é seguro)
    lUsuario.Free;    // libera o objeto TUsuario
  end;
end;
```

Também dá para validar um objeto que você já tem, sem passar pelo `Parser<T>`:

```pascal
lErros := ValidateProperties(meuObjeto);
```

> **Atenção à memória:** `TValidateResults` e `Parser<T>` precisam de `Free` explícito.

## Atributos disponíveis

| Atributo | Tipos | O que valida |
|---|---|---|
| `[NotEmpty]` | string, array, lista | String não pode ser vazia/só espaços. Em array ou lista (inclusive de objetos), precisa ter itens |
| `[Between(min, max)]` | inteiros, float, string | Valor dentro do intervalo. Em **string**, mede o **comprimento** |
| `[Min(x)]` / `[Max(x)]` | inteiros, float | Valor maior/menor ou igual ao limite |
| `[StringLength(min, max)]` | string | Comprimento dentro do intervalo |
| `[MaxLength(n)]` | string | Comprimento máximo |
| `[Regex(padrão, mensagem?)]` | string | Precisa casar com a expressão (não ancorada: use `^` e `$`). Vazio é aceito |
| `[Email]` | string | Formato de e-mail. Vazio é aceito |
| `[MustBeIn('a,b,c', separador?, caseSensitive?)]` | string, inteiros | Valor precisa estar na lista. Itens têm trim; ignora maiúsculas por padrão |
| `[MinLength(n)]` | string | Comprimento mínimo |
| `[Positive]` | inteiros, float | Valor maior que zero (use `Min(0)` para aceitar o zero) |
| `[MinItems(n)]` | array, lista | Pelo menos `n` itens |
| `[ItemCount(min, max)]` | array, lista | Quantidade de itens dentro do intervalo |
| `[Required]` | objeto | Objeto aninhado não pode ser `nil` (para string use `NotEmpty`) |
| `[AssertTrue]` | Boolean | Precisa ser `True` (ex.: aceite dos termos) |
| `[Past]` / `[Future]` | TDateTime, TDate, TTime | Data/hora no passado / no futuro (comparada com `Now`) |
| `[Url]` | string | URL absoluta `http` ou `https`. Vazio é aceito |
| `[Uuid]` | string | UUID no formato `8-4-4-4-12`, sem chaves. Vazio é aceito |
| `[IPv4]` | string | Endereço IPv4 (`a.b.c.d`, cada parte de 0 a 255). Vazio é aceito |
| `[Numeric]` | string | Somente dígitos (`0-9`). Vazio é aceito |
| `[Alphanumeric]` | string | Somente letras e dígitos (`A-Z`, `a-z`, `0-9`). Vazio é aceito |
| `[Cpf]` | string | CPF válido (dígitos verificadores), com ou sem máscara. Vazio é aceito |
| `[Cnpj]` | string | CNPJ válido, com ou sem máscara. Aceita o CNPJ alfanumérico. Vazio é aceito |

Notas:

- Os atributos de valor (`Min`, `Max`, `Between`) aceitam limites inteiros ou float. `Min(0.5)` em um `Integer`
  exige pelo menos 1.
- Várias regras no mesmo campo são todas avaliadas; todas as mensagens aparecem.
- `Min` e `Max` são classes chamadas `MinAttribute` e `MaxAttribute` (o Delphi aceita `[Min(18)]` normalmente),
  então não colidem com `System.Math.Min`/`Max`.
- A classe se chama `StringLength` (e não `Length`) para não esconder `System.Length`.

## Mensagem de erro personalizada

Todo atributo aceita, como **último parâmetro opcional**, a mensagem a usar no lugar da padrão:

```pascal
[NotEmpty('informe o nome')]
[Between(18, 100, 'idade fora do permitido')]
[Regex('^[A-Z]{3}$', 'código inválido')]
[MustBeIn('a,b', ',', False, 'opção inválida')]   // aqui é preciso informar separador e caseSensitive antes
[ItemCount(1, 5, 'envie de 1 a 5 itens')]
```

- A mensagem vale para todos os erros daquele atributo: a regra do array e cada item (`[1] sua mensagem`).
- Mensagem vazia (ou omitida) mantém o texto padrão.
- Um validador próprio **sem construtor** já aceita a mensagem (`[MeuValidador('texto')]`). Se ele tem construtor,
  declare `const AMessage: String = ''` como último parâmetro e chame `inherited Create(AMessage)`.
- Quem faz a troca é o framework. Chamando `ValidateString` & cia. direto (como nos testes de unidade do seu
  validador), você recebe a mensagem original.

## Formato dos erros

`TValidateResults` é um `TObjectDictionary<String, TList<String>>`: a chave é o campo e o valor é a lista de
mensagens daquele campo.

| Situação | Chave |
|---|---|
| Campo simples | `nome` |
| Campo com `[JSONProp('nome_completo')]` | `nome_completo` (o nome que está no JSON) |
| Objeto aninhado | `cliente.nome` |
| Item de `TList<T>`, `TObjectList<T>` ou array de objetos | `itens[1].nome` |
| Regra entre campos (`IValidatable`) | a chave que a regra escolher, com o mesmo prefixo do objeto |

Em arrays e listas de tipos simples, **uma** entrada por campo reúne a regra do array e os erros dos itens, com o
índice: `at most 2 items; [1] value must be between 1 and 10; [3] value must be between 1 and 10`.

Objetos já visitados na cadeia atual são ignorados, então referências circulares não causam laço infinito.

## Tipos suportados

| Tipo da propriedade | Comportamento |
|---|---|
| `string` | Validado (`ValidateString`) |
| `Integer`, `Int64` e demais inteiros | Validado (`ValidateInteger`) |
| `Double`, `Single`, `Extended`, `Currency` | Validado (`ValidateFloat`) |
| `Boolean` | `ValidateBoolean`. Os atributos prontos ignoram |
| `TDateTime`, `TDate`, `TTime` | `ValidateDateTime`. Os atributos prontos ignoram |
| `TArray<T>`, array estático, `TList<T>`, `TObjectList<T>` | Regra do array (`ValidateCount`) e depois cada item pelo método do seu tipo |
| Objetos, listas e arrays de objetos | Campos validados recursivamente. O próprio atributo da propriedade vai para `ValidateValue` |
| Enum, `set` | `ValidateValue`. Os atributos prontos ignoram |
| Outros (record, variant, interface...) | Lança exceção, avisando atributo e tipo, a menos que o validador trate em `ValidateValue` |

Limitações conhecidas: uma lista `nil` não é validada (um array `nil` é tratado como vazio), e arrays estáticos
multidimensionais não são suportados.

## Criando seu próprio validador

Todo validador herda de `TCustomAttributeValidation`. A classe base lê a propriedade por RTTI, escolhe o método
certo pelo tipo, percorre arrays e listas e monta o resultado com o nome do campo. O seu validador só precisa dizer
**qual é a mensagem de erro de um valor inválido**.

### Em 3 passos

1. Herde de `TCustomAttributeValidation`.
2. Sobrescreva (`override`) **só** o método do tipo que interessa. Devolva `''` se o valor é válido, ou a mensagem
   de erro se é inválido.
3. Use o atributo na propriedade: `[SeuAtributo]` ou `[SeuAtributo(parametros)]`.

Modelo para copiar (sem parâmetros, não precisa de construtor):

```pascal
type
  /// <summary>Descrição do que valida.</summary>
  MeuValidador = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

function MeuValidador.ValidateString(const AValue: String): String;
begin
  Result := '';                              // válido

  if <o valor é inválido> then
    Result := 'mensagem do erro';
end;
```

### Qual método sobrescrever

| Método | Chamado para |
|---|---|
| `ValidateString(const AValue: String)` | `string` |
| `ValidateInteger(const AValue: Int64)` | `Integer`, `Int64`, `Byte`, `Word`... (sempre como `Int64`) |
| `ValidateFloat(const AValue: Extended)` | `Double`, `Single`, `Extended`, `Currency` |
| `ValidateBoolean(const AValue: Boolean)` | `Boolean` |
| `ValidateDateTime(const AValue: TDateTime)` | `TDateTime`, `TDate`, `TTime` |
| `ValidateValue(const AValue: TValue)` | todo o resto: enum, `set`, objetos (inclusive `nil`), records... |
| `ValidateCount(const ACount: Integer)` | o **array/lista inteiro** (número de itens), antes dos itens |

Todos retornam `String`. Os que você não sobrescrever são sempre válidos. Cada método tem um nome próprio, então não
há `overload` nem ambiguidade de tipo (`Integer` × `Int64` × `Double`).

### Exemplo 1: string, com parâmetro

```pascal
type
  /// <summary>String precisa começar com o prefixo informado.</summary>
  StartsWith = class(TCustomAttributeValidation)
  private
    FPrefix: String;
  public
    constructor Create(const APrefix: String);
    function ValidateString(const AValue: String): String; override;
  end;

constructor StartsWith.Create(const APrefix: String);
begin
  FPrefix := APrefix;
end;

function StartsWith.ValidateString(const AValue: String): String;
begin
  Result := '';

  if not AValue.StartsWith(FPrefix) then
    Result := Format('value must start with "%s"', [FPrefix]);
end;
```

### Exemplo 2: número

`ValidateInteger` recebe qualquer tipo inteiro. Para valer também para `Double`, implemente `ValidateFloat`:

```pascal
type
  /// <summary>Número precisa ser múltiplo do fator informado.</summary>
  MultipleOf = class(TCustomAttributeValidation)
  private
    FFactor: Int64;
  public
    constructor Create(AFactor: Int64);
    function ValidateInteger(const AValue: Int64): String; override;
  end;

constructor MultipleOf.Create(AFactor: Int64);
begin
  FFactor := AFactor;
end;

function MultipleOf.ValidateInteger(const AValue: Int64): String;
begin
  Result := '';

  if AValue mod FFactor <> 0 then
    Result := Format('value must be a multiple of %d', [FFactor]);
end;
```

### Exemplo 3: data e boolean

```pascal
type
  /// <summary>Data precisa ser futura.</summary>
  FutureDate = class(TCustomAttributeValidation)
  public
    function ValidateDateTime(const AValue: TDateTime): String; override;
  end;

  /// <summary>Boolean precisa ser True (ex.: aceite dos termos).</summary>
  MustBeTrue = class(TCustomAttributeValidation)
  public
    function ValidateBoolean(const AValue: Boolean): String; override;
  end;

function FutureDate.ValidateDateTime(const AValue: TDateTime): String;
begin
  Result := '';
  if AValue <= Now then
    Result := 'date must be in the future';
end;

function MustBeTrue.ValidateBoolean(const AValue: Boolean): String;
begin
  Result := '';
  if not AValue then
    Result := 'must be accepted';
end;
```

### Exemplo 4: enum, objeto e outros tipos (`TValue`)

Para tipos sem método próprio, o valor chega como `TValue`. Use `AValue.Kind` e `AsOrdinal`, `AsObject`,
`AsExtended`... para inspecioná-lo. Um objeto `nil` chega como `TValue` vazio (`IsEmpty`):

```pascal
type
  /// <summary>Objeto não pode ser nil.</summary>
  NotNil = class(TCustomAttributeValidation)
  public
    function ValidateValue(const AValue: TValue): String; override;
  end;

function NotNil.ValidateValue(const AValue: TValue): String;
begin
  Result := '';
  if AValue.IsEmpty then
    Result := 'value is required';
end;
```

Se o seu validador receber um tipo que não suporta, lance uma exceção (uso incorreto do atributo, não dado
inválido). Os atributos prontos fazem isso em `ValidateValue` para tipos como record e variant.

### Exemplo 5: regra para o array inteiro

`ValidateCount` recebe o número de itens e roda antes de os itens serem validados. Os erros dos itens continuam
sendo reportados junto:

```pascal
type
  /// <summary>Array/lista pode ter no máximo N itens.</summary>
  MaxItems = class(TCustomAttributeValidation)
  private
    FMax: Integer;
  public
    constructor Create(AMax: Integer);
    function ValidateCount(const ACount: Integer): String; override;
  end;

function MaxItems.ValidateCount(const ACount: Integer): String;
begin
  Result := '';
  if ACount > FMax then
    Result := Format('at most %d items', [FMax]);
end;
```

### Exemplo 6: reportar o erro com exceção (opcional)

O jeito recomendado é **retornar** a mensagem, como nos exemplos acima. Mas, se o seu validador chama um código
que já levanta exceção para dado inválido (um parse de CPF, uma conversão de data), você pode deixar a exceção
subir: levante `EValidationError` e o framework usa a mensagem como erro do campo (ou do item, em arrays).

```pascal
type
  /// <summary>String só pode ter dígitos.</summary>
  OnlyDigits = class(TCustomAttributeValidation)
  public
    function ValidateString(const AValue: String): String; override;
  end;

function OnlyDigits.ValidateString(const AValue: String): String;
var
  lChar: Char;
begin
  Result := '';

  for lChar in AValue do
    if not CharInSet(lChar, ['0'..'9']) then
      raise EValidationError.Create('only digits');   // no lugar de: Result := 'only digits'
end;
```

- Funciona em todos os métodos (`ValidateString`, `ValidateInteger`, `ValidateCount`...). Em arrays, a exceção de
  um item não impede a validação dos próximos.
- **Só `EValidationError` é capturada.** Qualquer outra exceção (um `nil` não tratado, uma divisão por zero) é um bug
  do validador e continua subindo para quem chamou `ValidateProperties`.
- `EValidationError` sem mensagem vira `invalid value`.
- Exceções são mais lentas e o depurador do Delphi para em cada uma (com "Break on exceptions" ligado). Por isso
  prefira retornar a string quando o erro é um caso comum, como um campo de formulário preenchido errado.
- Fora do framework, chamando o método direto (`OnlyDigits.Create.ValidateString('x')`), a exceção chega até você.

### Usando

```pascal
type
  TPedido = class
  private
    Fcodigo: string;
    Fquantidade: Integer;
    Flotes: TArray<Integer>;
  public
    [StartsWith('PED-')]
    property codigo: string read Fcodigo write Fcodigo;

    [MultipleOf(5)]
    property quantidade: Integer read Fquantidade write Fquantidade;

    // arrays e listas funcionam sem código extra: cada item passa pelo ValidateInteger
    [MultipleOf(5)]
    [MaxItems(10)]
    property lotes: TArray<Integer> read Flotes write Flotes;
  end;
```

Com `{"codigo": "X-1", "quantidade": 3, "lotes": [5, 7]}` o resultado é:

```
codigo     -> value must start with "PED-"
quantidade -> value must be a multiple of 5
lotes      -> [1] value must be a multiple of 5
```

### Testando o seu validador

Atributos são classes comuns: dá para testar o validador direto, sem montar uma classe com propriedade:

```pascal
procedure TTestes.ValidadorStartsWith;
var
  lValidador: StartsWith;
begin
  lValidador := StartsWith.Create('PED-');
  try
    Assert.AreEqual('', lValidador.ValidateString('PED-1'));
    Assert.AreEqual('value must start with "PED-"', lValidador.ValidateString('X'));
  finally
    lValidador.Free;
  end;
end;
```

Para testar integrado (nome do campo, arrays, aninhamento), use `ValidateProperties(objeto)`.

### Boas práticas

- **Prefira retornar a mensagem** a levantar exceção para dado inválido (veja o
  [exemplo 6](#exemplo-6-reportar-o-erro-com-exceção-opcional) para quando a exceção compensa). Para uso incorreto
  do atributo (tipo não suportado), lance uma exceção comum, que não é `EValidationError`.
- **Aceite vazio em validadores de formato** (como `Regex` e `Email` fazem) e deixe a obrigatoriedade para o
  `[NotEmpty]`. Assim o campo opcional continua opcional e o desenvolvedor combina as regras como quiser.
- **Mensagens curtas, estáveis e em minúscula**, como as dos atributos prontos. Quem consome a API pode depender
  do texto.
- **Mantenha o validador sem estado** depois do construtor: a mesma instância do atributo é compartilhada por
  todas as validações daquela propriedade (inclusive de várias threads).
- **Cuidado com nomes que colidem com a RTL** (`Length`, `Min`, `Max`, `Trim`...). Uma classe com esse nome esconde a
  função original em toda unit que importar a sua. O Delphi aceita o sufixo `Attribute` no nome da classe
  (`MinAttribute` é usado como `[Min]`), o que resolve a colisão sem mudar o uso.
- **Valide só o valor recebido.** Regras que olham outros campos vão em [`IValidatable`](#regras-entre-campos-ivalidatable).

Os exemplos acima são compilados e testados em `tests/Tests.pas` (`StartsWith`, `MultipleOf`, `FutureDate`,
`MustBeTrue`, `NotNil`, `MaxItems`, `OnlyDigits`...).

## Regras entre campos (IValidatable)

Atributos enxergam **uma** propriedade por vez. Para regras que envolvem vários campos ("senha = confirmação",
"fim depois do início"), a classe implementa `IValidatable`:

```pascal
uses
  System.Generics.Defaults,   // TSingletonImplementation
  Lims.Validate.Attributes;

type
  TCadastro = class(TSingletonImplementation, IValidatable)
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

procedure TCadastro.Validate(const AErrors: IValidationErrors);
begin
  if Fsenha <> Fconfirmacao then
    AErrors.Add('confirmacao', 'must match senha');

  if Ffim < Finicio then
    AErrors.Add('fim', 'must be after inicio');
end;
```

Com `{"senha": "", "confirmacao": "x", "inicio": 1, "fim": -5}` o resultado é:

```
senha       -> value cannot be empty
confirmacao -> must match senha
fim         -> value must be at least 0; must be after inicio   (duas mensagens na lista de "fim")
```

Como funciona:

- `Validate` é chamado **depois** dos atributos do objeto, e **sempre**, mesmo que algum atributo tenha falhado,
  para o chamador receber todos os erros de uma vez. Proteja-se dentro do `Validate` se precisar de valores válidos.
- `AErrors.Add(campo, mensagem)` usa o campo que você passar como chave (use o nome do campo **no JSON**).
  Vários erros podem ir para o mesmo campo, também junto com erros de atributos. Mensagem vazia é ignorada.
- Funciona em objetos aninhados, em itens de listas e arrays de objetos, e via `Parser<T>`: a chave ganha o mesmo
  prefixo (`cliente.confirmacao`, `itens[2].fim`).
- **Não use `TInterfacedObject`** (nem outra classe com contagem de referência) como base, a menos que o objeto
  já seja mantido por uma variável de interface: a validação libera a interface ao terminar e o objeto seria
  destruído. `TSingletonImplementation` (`System.Generics.Defaults`) não faz contagem de referência.

## Rodando os testes

Os testes usam [DUnitX](https://github.com/VSoftTechnologies/DUnitX). Abra `MainTest.dproj` no Delphi e execute, ou
compile pela linha de comando e rode `MainTest.exe`.
