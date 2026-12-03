# PedeAi

Aplicativo mobile de restaurante desenvolvido em Flutter para a disciplina de Desenvolvimento Mobile.

## Integrantes

| Integrante | GitHub |
|---|---|
| Lucas Monteiro Ribas | Lucas Monteiro Ribas |
| Matheus Galvão Vieira | MatheusGalvao |

## Objetivo

O PedeAi permite que clientes criem uma conta, vejam o cardápio de um restaurante, pesquisem e filtrem produtos, montem a sacola e finalizem o pedido informando endereço de entrega e forma de pagamento. Os pedidos ficam salvos e podem ser consultados no histórico.

## Tecnologias

- Flutter e Dart
- Provider (gerenciamento de estado)
- Firebase Authentication (login com e-mail e senha)
- Cloud Firestore (banco de dados online)
- SharedPreferences (dados locais do aparelho)
- `http` (consulta à API ViaCEP)
- `geolocator` (permissão e posição GPS)
- `geocoding` (conversão de coordenadas em endereço)

## Funcionalidades

### Parte 1
- Login e cadastro com validação dos formulários
- Cardápio com pesquisa e filtro por categoria
- Sacola: adicionar, alterar quantidade, remover e ver total
- Navegação entre telas e mensagens de feedback

### Parte 2
- **Autenticação real (Firebase Auth):** cadastro, login, logout, sessão mantida ao reabrir o app, recuperação de senha por e-mail e troca de senha com confirmação da senha atual. Nenhuma tela de cliente abre sem login (`AuthGate`).
- **Banco de dados (Cloud Firestore):** perfil do usuário, cardápio, endereços salvos e pedidos. As regras de segurança (`firestore.rules`) impedem que um usuário acesse dados de outro.
- **Checkout com formulário:** dados de quem recebe, endereço de entrega (CEP, rua, número, complemento, bairro, cidade e UF), escolha de endereço salvo, forma de pagamento (Pix, cartão na entrega ou dinheiro com troco) e observações, tudo com validação.
- **Meus pedidos:** histórico com itens, endereço, pagamento e valores.
- **Meus endereços:** CRUD completo de endereços.
- **Minha conta:** edição de nome e telefone e alteração de senha.
- **SharedPreferences:** lembra o e-mail no login e a última forma de pagamento usada.

### Parte 3
- **ViaCEP:** ao informar os oito dígitos do CEP no cadastro de endereço ou checkout, o app consulta `https://viacep.com.br/ws/{cep}/json/` e sugere rua, bairro, cidade e UF. O campo também tem um botão de busca. A consulta usa timeout e informa CEP inválido/não encontrado ou falta de conexão; o preenchimento manual continua disponível.
- **GPS:** o botão **Usar minha localização atual** solicita permissão enquanto o app está em uso, lê as coordenadas e faz geocodificação reversa para sugerir o endereço. Android/iOS/macOS usam o geocoder nativo; no navegador, o app consulta o Photon (dados do OpenStreetMap). Quando há CEP, o ViaCEP complementa a sugestão. Coordenadas e horário da atualização são salvos em `users/{uid}` no Firestore, vinculados à conta autenticada; endereços salvos também aceitam latitude e longitude. As regras mantêm o acesso restrito ao próprio usuário.
- **Permissões:** Android solicita localização aproximada ou precisa; iOS explica que a localização serve para preencher o endereço de entrega. Se a permissão for negada permanentemente ou o serviço estiver desligado, o app oferece abrir as configurações correspondentes.

## Melhorias em relação à Parte 1

- Mais formulários, conforme o feedback do professor: checkout, endereços, perfil, troca de senha e recuperação de senha.
- Validações centralizadas em `lib/utils/validators.dart`.
- Produtos saíram de dentro da `HomeScreen` e passaram para o banco (`ProductService` e `ProductProvider`).
- Corrigido o login, que antes não conferia a senha de contas cadastradas.
- Corrigido o logout com verificação duplicada.
- Criada a pasta `assets/images/`, declarada no `pubspec.yaml`, que impedia o build.

## Arquitetura

```
lib/
  data/        cardápio inicial gravado no Firestore (seed)
  models/      modelos de dados (usuário, produto, endereço, pedido)
  services/    acesso ao Firebase e ao SharedPreferences
  providers/   gerenciamento de estado (Provider)
  utils/       validações e formatações
  views/       telas (auth e client)
  widgets/     componentes reutilizáveis
```

As telas só conversam com os **providers**, que usam os **services** para acessar o Firebase.

## Estrutura do banco (Cloud Firestore)

| Coleção | Conteúdo |
|---|---|
| `users/{uid}` | nome, e-mail e telefone do usuário |
| `users/{uid}/addresses/{id}` | endereços salvos do usuário |
| `products/{id}` | cardápio (criado automaticamente na primeira execução) |
| `orders/{id}` | pedidos com `userId`, itens, endereço, pagamento, valores e data |

A senha **não** fica no Firestore: ela é gerenciada pelo Firebase Authentication.

## Instalação e configuração

### Pré-requisitos
- Flutter 3.47 ou superior com Dart 3.13 ou superior (`flutter doctor` sem erros)
- Git, Android Studio/emulador Android ou aparelho Android com depuração USB
- Node.js/npm (para instalar e executar o Firebase CLI)
- Para compilar e executar no iOS, macOS com Xcode e um simulador/aparelho iOS

### Passo a passo

```bash
git clone https://github.com/lucasbasani/delivery_app.git
cd delivery_app
```

1. Configure um projeto Firebase pelo [Firebase Console](https://console.firebase.google.com): habilite **Authentication > E-mail/senha** e crie o **Cloud Firestore**.
2. Instale e autentique o Firebase CLI; selecione o projeto:
   ```bash
   npm install -g firebase-tools
   firebase login
   firebase use --add <id-do-projeto>
   ```
3. Instale o FlutterFire CLI (`dart pub global activate flutterfire_cli`) e execute `flutterfire configure`. Confira que `lib/firebase_options.dart` foi gerado para as plataformas usadas. No Android, confira também a configuração do Google Services exigida pelo Firebase.
4. Publique as regras de segurança com `firebase deploy --only firestore:rules` ou cole `firestore.rules` em **Firestore > Regras** no Console e publique.
5. Rode `flutter pub get` e depois `flutter run`.
6. No emulador, defina uma localização nas configurações/controles estendidos do emulador antes de testar o botão de GPS. Em aparelho físico, habilite os serviços de localização e aceite a permissão quando o app solicitar.

As permissões nativas de localização já estão declaradas em `AndroidManifest.xml` e `Info.plist`. Na primeira execução, crie uma conta pela tela **Criar conta**. O cardápio é gravado no banco automaticamente.

### Conta de teste
- E-mail: _(preencher)_
- Senha: _(preencher)_

### Atividades de cada integrante

| Integrante | Atividades |
|---|---|
| Lucas Monteiro Ribas | _Preencher atividades realizadas_ |
| Matheus Galvão Vieira | _Preencher atividades realizadas_ |

## Particularidades e limitações

- Pagamentos com cartão são feitos na entrega; o app não coleta dados de cartão.
- O status do pedido é sempre "Recebido", pois não há painel do restaurante.
- A taxa de entrega é fixa (R$ 6,00).
- A regra de escrita em `products` deve ser trocada para `false` depois que o cardápio for criado.
- A consulta ViaCEP exige internet; sem conexão, o endereço ainda pode ser preenchido manualmente.
- O GPS depende de permissão do usuário e do serviço de localização ativo no aparelho.
- A precisão do GPS emulador depende da localização definida manualmente nos controles do emulador.
- A geocodificação reversa pode não retornar rua, CEP ou outros campos em alguns locais; esses campos podem ser preenchidos/ajustados manualmente.
- No navegador, a posição depende da permissão do Chrome e do contexto seguro (HTTPS ou localhost). A geocodificação Photon exige internet, pode não retornar CEP e está sujeita a limites de uso e disponibilidade do serviço público; as coordenadas são enviadas ao serviço para obter o endereço. A tela mostra a atribuição ao OpenStreetMap.
- No celular, o plugin de geocodificação usa os serviços nativos da plataforma, que também podem limitar consultas ou não encontrar um endereço em alguns locais.
