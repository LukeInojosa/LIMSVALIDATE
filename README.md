# LIMSVALIDATE

Validação declarativa de campos para Delphi, baseada em atributos e integrada ao
[GBJSON](https://github.com/willder-root/GBJSON). Você marca as propriedades de uma classe com atributos
(`[NotEmpty]`, `[Between(18,100)]`...), converte um JSON para a classe e recebe de volta os erros agrupados por campo.

- [Instalação](#instalação)
- [Uso rápido](#uso-rápido)
- [Atributos disponíveis](#atributos-disponíveis)
- [Formato dos erros](#formato-dos-erros)
- [Tipos suportados](#tipos-suportados)
- [Criando seu próprio validador](#criando-seu-próprio-validador)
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
| `[NotEmpty]` | string, array, lista | String não pode ser vazia/só espaços. Em array ou lista, precisa ter itens |
| `[Between(min, max)]` | inteiros, float, string | Valor dentro do intervalo. Em **string**, mede o **comprimento** |
| `[Min(x)]` / `[Max(x)]` | inteiros, float | Valor maior/menor ou igual ao limite |
| `[StringLength(min, max)]` | string | Comprimento dentro do intervalo |
| `[MaxLength(n)]` | string | Comprimento máximo |
| `[Regex(padrão, mensagem?)]` | string | Precisa casar com a expressão (não ancorada: use `^` e `$`). Vazio é aceito |
| `[Email]` | string | Formato de e-mail. Vazio é aceito |
| `[MustBeIn('a,b,c', separador?, caseSensitive?)]` | string, inteiros | Valor precisa estar na lista. Itens têm trim; ignora maiúsculas por padrão |

Notas:

- Os atributos de valor (`Min`, `Max`, `Between`) aceitam limites inteiros ou float. `Min(0.5)` em um `Integer`
  exige pelo menos 1.
- Várias regras no mesmo campo são todas avaliadas; todas as mensagens aparecem.
- `Min` e `Max` têm o mesmo nome de `System.Math.Min`/`Max`. Se uma unit usar `System.Math` junto com esta
  biblioteca e der erro de compilação numa chamada `Min(a, b)`, qualifique: `System.Math.Min(a, b)`.
- A classe se chama `StringLength` (e não `Length`) para não esconder `System.Length`.

## Formato dos erros

`TValidateResults` é um `TObjectDictionary<String, TList<String>>`: a chave é o campo e o valor é a lista de
mensagens daquele campo.

| Situação | Chave |
|---|---|
| Campo simples | `nome` |
| Campo com `[JSONProp('nome_completo')]` | `nome_completo` (o nome que está no JSON) |
| Objeto aninhado | `cliente.nome` |
| Item de `TList<T>`, `TObjectList<T>` ou array de objetos | `itens[1].nome` |

Em arrays e listas de tipos simples, **uma** entrada por campo reúne os erros dos itens, com o índice:
`[1] value must be between 1 and 10; [3] value must be between 1 and 10`.

Objetos já visitados na cadeia atual são ignorados, então referências circulares não causam laço infinito.

## Tipos suportados

| Tipo da propriedade | Comportamento |
|---|---|
| `string`, `Integer`, `Int64`, `Double`/`Extended` | Validado |
| `TArray<T>`, array estático (de tipos simples) | Validado item a item |
| `TList<T>`, `TObjectList<T>` (de tipos simples) | Validado item a item |
| Objetos, listas e arrays de objetos | Validados recursivamente (cada campo pelos seus atributos) |
| Enum, `Boolean`, `TDateTime`, `set` | Ignorados (sem erro) |
| Outros (record, variant, interface...) com atributo | Lança exceção, avisando propriedade e tipo |

Limitações conhecidas: uma lista `nil` não é validada (um array `nil` é tratado como vazio), e arrays estáticos
multidimensionais não são suportados.

## Criando seu próprio validador

Todo validador herda de `TCustomAttributeValidation`. A classe base já cuida de ler a propriedade por RTTI,
despachar pelo tipo e validar arrays/listas item a item. O seu validador só precisa dizer **o que é um valor
inválido**.

### Passo a passo

1. Herde de `TCustomAttributeValidation`.
2. Guarde os parâmetros do atributo em campos, preenchidos no construtor.
3. Sobrescreva (`overload; override;`) **somente** os `Check` dos tipos que fazem sentido para o seu validador:

   | Overload | Chamado para |
   |---|---|
   | `Check(AFieldName: String; AValue: String)` | `string` |
   | `Check(AFieldName: String; AValue: Integer)` | `Integer` |
   | `Check(AFieldName: String; AValue: Int64)` | `Int64` |
   | `Check(AFieldName: String; AValue: Extended)` | `Double`, `Extended`... |

   Os tipos que você não sobrescrever são simplesmente ignorados (sempre válidos).
4. Retorne `Default(TValidateResult)` se o valor é válido, ou
   `TValidateResult.Create(AFieldName, 'mensagem')` se é inválido.
5. Use o atributo na propriedade: `[SeuAtributo(parametros)]`.

### Exemplo 1: validador de string

```pascal
type
  /// <summary>String precisa começar com o prefixo informado.</summary>
  StartsWith = class(TCustomAttributeValidation)
  private
    FPrefix: String;
  public
    constructor Create(const APrefix: String);
    function Check(AFieldName: String; AValue: String): TValidateResult; overload; override;
  end;

constructor StartsWith.Create(const APrefix: String);
begin
  FPrefix := APrefix;
end;

function StartsWith.Check(AFieldName: String; AValue: String): TValidateResult;
begin
  Result := Default(TValidateResult); // válido

  if not AValue.StartsWith(FPrefix) then
    Result := TValidateResult.Create(AFieldName,
      Format('value must start with "%s"', [FPrefix]));
end;
```

### Exemplo 2: validador numérico

Como `Integer` e `Int64` são overloads diferentes, o mais simples é implementar um e encaminhar o outro:

```pascal
type
  /// <summary>Número precisa ser múltiplo do fator informado.</summary>
  MultipleOf = class(TCustomAttributeValidation)
  private
    FFactor: Int64;
  public
    constructor Create(AFactor: Int64);
    function Check(AFieldName: String; AValue: Integer): TValidateResult; overload; override;
    function Check(AFieldName: String; AValue: Int64): TValidateResult; overload; override;
  end;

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
  Result := Default(TValidateResult); // válido

  if AValue mod FFactor <> 0 then
    Result := TValidateResult.Create(AFieldName,
      Format('value must be a multiple of %d', [FFactor]));
end;
```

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

    // arrays e listas funcionam sem código extra: cada item passa pelo Check
    [MultipleOf(5)]
    property lotes: TArray<Integer> read Flotes write Flotes;
  end;
```

Com `{"codigo": "X-1", "quantidade": 3, "lotes": [5, 7]}` o resultado é:

```
codigo     -> value must start with "PED-"
quantidade -> value must be a multiple of 5
lotes      -> [1] value must be a multiple of 5
```

### Boas práticas

- **Não lance exceção para dado inválido.** Exceção é para uso incorreto do atributo; dado inválido vira
  `TValidateResult`.
- **Aceite vazio em validadores de formato** (como `Regex` e `Email` fazem) e deixe a obrigatoriedade para o
  `[NotEmpty]`. Assim o campo opcional continua opcional e o desenvolvedor combina as regras como quiser.
- **Mensagens curtas e estáveis.** Quem consome a API pode depender do texto.
- **Use `AFieldName` exatamente como recebido** na chave do resultado: ele já é o nome do campo no JSON.
- **Cuidado com nomes que colidem com a RTL** (`Length`, `Min`, `Max`, `Trim`...). Uma classe com esse nome esconde a
  função original em toda unit que importar a sua. Prefira nomes mais específicos.
- **Precisa de uma regra para o array inteiro** (e não item a item)? Sobrescreva também os overloads
  `Check(AFieldName; TArray<...>)`. O `NotEmpty` faz isso para exigir pelo menos um item; veja
  `src/Lims.Validate.Attributes.pas`.

Os exemplos acima são compilados e testados em `tests/Tests.pas` (`StartsWith` e `MultipleOf`).

## Rodando os testes

Os testes usam [DUnitX](https://github.com/VSoftTechnologies/DUnitX). Abra `MainTest.dproj` no Delphi e execute, ou
compile pela linha de comando e rode `MainTest.exe`.
