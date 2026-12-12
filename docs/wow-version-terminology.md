# WoW version and localization terminology

Draft glossary for ATT documentation, localization reviews, and data audits.

## Terms to distinguish

| Term | Meaning in ATT documentation | Example |
| --- | --- | --- |
| Game flavor | A named variant of WoW. In an audit, use the name of the variant whose data or rules you checked. | Retail, Classic Era, Season of Discovery, Forever |
| Game client | The installed game application that loads the interface and runs the addon. | The WoW Classic client used to enter a Season of Discovery realm |
| Client branch | A named development or distribution line that produces a sequence of client builds. | Retail `ptr` and `ptr2` in the [UI source mirror](deprecated-wow-api-audit.md#client-versions-scanned). |
| Release channel | The audience or release status of a client branch. | Live, Public Test Realm (PTR), beta |
| Realm | A named game server that a player can select where the product uses realms. | A named Classic Era realm |
| Realm ruleset | The rules that apply to a realm or character. | PvE, PvP, Hardcore |
| Expansion | A named generation of game content. The same expansion can appear in multiple flavors. | Mists of Pandaria in the original release and Mists of Pandaria Classic |
| Content phase | A stage in a content rollout that can control when encounters, items, or quests become available. | Season of Discovery Phase 2 |
| Season | A named or numbered period of play with its own progression or rewards. | Season of Discovery, Midnight Season 1 |
| Patch version | The dotted client version, usually `major.minor.patch`. | `12.1.7` |
| Build number | The identifier of one particular client build. A full build label can combine the patch version and build number. | `71319` in `12.1.7.71319` |
| Interface version | The addon compatibility number used in `## Interface` in a `.toc` file. | `120107` for `12.1.7` |
| Locale | The language and regional variety of a localized string. | `zhTW`, `zhCN`, `esES`, `esMX` |
| Region | The service region associated with the account, realm, or data being checked. | Americas, Europe, Korea, Taiwan, China |

## Examples from ATT

- The Retail parser configuration describes the **Retail** flavor, sets `DataPhase` to `MID` for **Midnight**, and uses `[12, 1, 7, 71319]` for patch **12.1.7**, build **71319**. `GetBuildInfo()` returns the interface version separately as its fourth value. ATT stores that value in `app.GameBuildVersion`. [Retail configuration](../.contrib/.db/standard/.config/retail/retail.config) · [ATT API wrappers](../src/WoW%20API%20Wrappers.lua) · [GetBuildInfo](https://warcraft.wiki.gg/wiki/API_GetBuildInfo)
- Classic Era and Season of Discovery target the same client build, `1.15.9.71313`. ATT selects `Vanilla/` or `VanillaSOD/` using the active season. This is one client build serving two distinct game variants. [Classic Era configuration](../.contrib/.db/standard/.config/classic/01%20-%20Classic%20Era.config) · [Season of Discovery configuration](../.contrib/.db/season%20of%20discovery/.config/season%20of%20discovery.config) · [Blizzard setup instructions](https://news.blizzard.com/en-us/article/24029408/world-of-warcraft-classic-season-of-discovery-is-now-live)
- The Forever parser also sets `ANYCLASSIC`. At runtime ATT identifies Forever separately through `app.IsForever`. Use `ANYCLASSIC` when referring to the parser condition and **Forever** when identifying the game flavor. [Forever configuration](../.contrib/.db/forever/.config/forever.config) · [ATT API wrappers](../src/WoW%20API%20Wrappers.lua)

## Localization terms

The [game flavor audit](#game-flavor-audit) supports the ATT wording in the Game flavor column. The Russian **Вариант игры** entry remains a candidate pending a matching Blizzard announcement. The other term columns contain draft wording. Locale codes describe the text, so a region should be recorded separately when it affects an audit.

### Game variants and distribution

| ATT key | Locale | Game flavor | Game client | Client branch | Release channel | Realm | Realm ruleset |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `en` | `enUS` | Game flavor | Game client | Client branch | Release channel | Realm | Realm ruleset |
| `de` | `deDE` | WoW-Version | Spielclient | Client-Zweig | Veröffentlichungskanal | Realm | Realmregeln |
| `es` | `esES` | Versión del juego | Cliente del juego | Rama del cliente | Canal de publicación | Reino | Reglas del reino |
| `mx` | `esMX` | Versión del juego | Cliente del juego | Rama del cliente | Canal de publicación | Reino | Reglas del reino |
| `fr` | `frFR` | Version du jeu | Client du jeu | Branche du client | Canal de publication | Royaume | Règles du royaume |
| `it` | `itIT` | Versione del gioco | Client di gioco | Ramo del client | Canale di rilascio | Reame | Regole del reame |
| `ko` | `koKR` | 게임 버전 | 게임 클라이언트 | 클라이언트 분기 | 배포 채널 | 서버 | 서버 규칙 |
| `pt` | `ptBR` | Versão do jogo | Cliente do jogo | Ramificação do cliente | Canal de lançamento | Reino | Regras do reino |
| `ru` | `ruRU` | Вариант игры | Игровой клиент | Ветка клиента | Канал выпуска | Игровой мир | Правила игрового мира |
| `cn` | `zhCN` | 游戏版本 | 游戏客户端 | 客户端分支 | 发布渠道 | 服务器 | 服务器规则 |
| `tw` | `zhTW` | 遊戲版本 | 遊戲用戶端／遊戲客戶端 | 用戶端分支／客戶端分支 | 發布管道 | 伺服器 | 伺服器規則 |

### Content progression

| ATT key | Locale | Expansion | Content phase | Season |
| --- | --- | --- | --- | --- |
| `en` | `enUS` | Expansion | Content phase | Season |
| `de` | `deDE` | Erweiterung | Inhaltsphase | Saison |
| `es` | `esES` | Expansión | Fase de contenido | Temporada |
| `mx` | `esMX` | Expansión | Fase de contenido | Temporada |
| `fr` | `frFR` | Extension | Phase de contenu | Saison |
| `it` | `itIT` | Espansione | Fase dei contenuti | Stagione |
| `ko` | `koKR` | 확장팩 | 콘텐츠 단계 | 시즌 |
| `pt` | `ptBR` | Expansão | Fase de conteúdo | Temporada |
| `ru` | `ruRU` | Дополнение | Этап выхода контента | Сезон |
| `cn` | `zhCN` | 资料片 | 内容阶段 | 赛季 |
| `tw` | `zhTW` | 資料片 | 內容階段 | 賽季 |

### Version identifiers and localization

| ATT key | Locale | Patch version | Build number | Interface version | Locale label | Region |
| --- | --- | --- | --- | --- | --- | --- |
| `en` | `enUS` | Patch version | Build number | Interface version | Locale | Region |
| `de` | `deDE` | Patch-Version | Build-Nummer | Schnittstellenversion | Spracheinstellung | Region |
| `es` | `esES` | Versión del parche | Número de compilación | Versión de la interfaz | Configuración regional | Región |
| `mx` | `esMX` | Versión del parche | Número de compilación | Versión de la interfaz | Configuración regional | Región |
| `fr` | `frFR` | Version du correctif | Numéro de build | Version de l’interface | Paramètre régional | Région |
| `it` | `itIT` | Versione della patch | Numero di build | Versione dell’interfaccia | Impostazioni locali | Regione |
| `ko` | `koKR` | 패치 버전 | 빌드 번호 | 인터페이스 버전 | 로캘 | 지역 |
| `pt` | `ptBR` | Versão do patch | Número da compilação | Versão da interface | Localidade | Região |
| `ru` | `ruRU` | Версия обновления | Номер сборки | Версия интерфейса | Локаль | Регион |
| `cn` | `zhCN` | 补丁版本号 | 构建编号 | 界面版本号 | 区域语言设置 | 地区 |
| `tw` | `zhTW` | 更新版號 | 建置編號 | 介面版本號 | 語系 | 地區 |

In zhTW, “names vary by flavor” becomes **名稱依遊戲版本而異**. For a Retail audit row, use **遊戲版本** for 正式服, **資料片** for 《至暗之夜》, and **更新版號** for `12.1.7`.

## Game flavor audit

### In-game wording

The audit checked `GlobalStrings` in all 11 locales for Retail `12.1.7.71423`, Mists Classic `5.5.4.71317`, and Forever `1.60.1.71346`. The `CATALOG_SHOP_WOW_FLAVOR_*` keys name individual products or supply templates. None of the sampled tables contained a generic player-facing **Game flavor** label. [Retail export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=enUS) · [Mists Classic export](https://wago.tools/db2/GlobalStrings/csv?build=5.5.4.71317&locale=enUS) · [Forever export](https://wago.tools/db2/GlobalStrings/csv?build=1.60.1.71346&locale=enUS)

The closest in-game wording is `ERR_TRAVEL_PASS_WRONG_PROJECT`. The friends list compares WoW project IDs and uses this generic message when it has no project-specific message. Here **version** describes the friend’s game project. The table quotes Retail build `12.1.7.71423`. [Friends list code](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_FriendsFrame/Mainline/FriendsListUtil.lua#L83-L92) · [Message mapping](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_FriendsFrame/Mainline/FriendsListUtil.lua#L223-L225)

| Locale | In-game text | Source |
| --- | --- | --- |
| `enUS` | “This friend is playing a different version of World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=enUS&filter%5BID%5D=41275) |
| `deDE` | “Dieser Freund spielt eine andere Version von World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=deDE&filter%5BID%5D=41275) |
| `esES` | “Este amigo está jugando a una versión distinta de World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=esES&filter%5BID%5D=41275) |
| `esMX` | “Este amigo está jugando a otra versión de World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=esMX&filter%5BID%5D=41275) |
| `frFR` | “Ce contact joue à une version différente de World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=frFR&filter%5BID%5D=41275) |
| `itIT` | “Questo amico sta giocando con una versione differente di World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=itIT&filter%5BID%5D=41275) |
| `koKR` | “해당 친구는 다른 버전의 월드 오브 워크래프트에 접속해 있습니다.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=koKR&filter%5BID%5D=41275) |
| `ptBR` | “Este amigo está jogando uma versão diferente de World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=ptBR&filter%5BID%5D=41275) |
| `ruRU` | “Игрок играет в другую версию World of Warcraft.” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=ruRU&filter%5BID%5D=41275) |
| `zhCN` | “这名好友正在玩不同版本的《魔兽世界》。” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=zhCN&filter%5BID%5D=41275) |
| `zhTW` | “這名好友目前正在玩不同版本的魔獸世界。” | [GlobalStrings 41275](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=zhTW&filter%5BID%5D=41275) |

### Blizzard announcement wording

The English passages use *flavor* in three contexts. In 2024, “in all flavors of WoW” follows a reference to Dragonflight and Classic. In 2025, “no matter what flavor you prefer” introduces examples spanning modern and Classic play. In 2026, “in a variety of flavors” introduces a discussion of different Classic realms. [2024 English](https://news.blizzard.com/en-us/article/24056982/a-word-on-world-of-warcraft) · [2025 English](https://news.blizzard.com/en-us/article/24174878/a-word-on-world-of-warcraft-for-2025) · [2026 English](https://news.blizzard.com/en-us/article/24250385/catch-up-on-the-state-of-azeroth-in-our-recap)

| Locale | Published excerpt | Source |
| --- | --- | --- |
| `enUS` | “no matter what flavor you prefer” | [Article 24174878](https://news.blizzard.com/en-us/article/24174878/a-word-on-world-of-warcraft-for-2025) |
| `deDE` | “für alle WoW-Versionen” | [Article 24056982](https://news.blizzard.com/de-de/article/24056982/ein-wort-zu-world-of-warcraft) |
| `esES` | “No importa el tipo de aventura que prefiráis” | [Article 24174878](https://news.blizzard.com/es-es/article/24174878/sobre-world-of-warcraft-y-el-2025) |
| `esMX` | “Azeroth en todas sus versiones” | [Article 24174878](https://news.blizzard.com/es-mx/article/24174878/sobre-world-of-warcraft-en-2025) |
| `frFR` | “dans toutes les versions de World of Warcraft” | [Article 24056982](https://news.blizzard.com/fr-fr/article/24056982/quelques-mots-sur-world-of-warcraft) |
| `itIT` | “con qualche variazione” | [Article 24250385](https://news.blizzard.com/it-it/article/24250385/scopri-tutte-le-novita-dello-state-of-azeroth-con-il-nostro-riepilogo) |
| `koKR` | “다양한 형태로” | [Article 24250385](https://news.blizzard.com/ko-kr/article/24250385/%EC%95%84%EC%A0%9C%EB%A1%9C%EC%8A%A4+%ED%98%84%ED%99%A9+%EC%9A%94%EC%95%BD%EC%9D%84+%ED%99%95%EC%9D%B8%ED%95%98%EC%84%B8%EC%9A%94) |
| `ptBR` | “não importa qual seja a sua pedida” | [Article 24174878](https://news.blizzard.com/pt-br/article/24174878/uma-palavrinha-sobre-world-of-warcraft-em-2025) |
| `ruRU` | No matching Russian edition found for the articles above. | — |
| `zhCN` | “不论你喜欢哪种玩法” | [Article 24174878](https://wow.blizzard.cn/news/24174878/) |
| `zhTW` | “不論你喜愛的是哪一個版本” | [Article 24174878](https://news.blizzard.com/zh-tw/article/24174878/2025) |

The 2026 recap also uses **以各種風貌** in zhTW and **以丰富多样的形式** in zhCN when discussing Classic realms. The ATT labels use the localized word for “version” from the friends-list message where supported. The German label follows the published **WoW-Versionen** wording, and the zhTW label uses the wording documented for the **Game Version** launcher menu. [Traditional Chinese recap](https://news.blizzard.com/zh-tw/article/24250385/%E5%9C%A8%E6%88%91%E5%80%91%E7%9A%84%E5%9B%9E%E9%A1%A7%E4%B8%AD%E5%BF%AB%E9%80%9F%E6%8E%8C%E6%8F%A1%E8%89%BE%E6%BE%A4%E6%8B%89%E6%96%AF%E7%B8%BD%E8%A6%BD%E7%9A%84%E5%85%A7%E5%AE%B9) · [Simplified Chinese recap](https://wow.blizzard.cn/news/24250385/)

## Source wording

| Context | English | Traditional Chinese | Source |
| --- | --- | --- | --- |
| Battle.net launcher menu | Game Version | 遊戲版本 | [English](https://news.blizzard.com/en-gb/article/24304160/the-world-of-warcraft-forever-beta-now-live) · [Traditional Chinese](https://news.blizzard.com/zh-tw/article/24304160/beta) |
| Rules selected in Forever | ruleset | 規則 | [English](https://news.blizzard.com/en-us/article/24302070/choose-your-ruleset-in-world-of-warcraft-forever) · [Traditional Chinese](https://news.blizzard.com/zh-tw/article/24302070/%E5%9C%A8%E3%80%8A%E9%AD%94%E7%8D%B8%E4%B8%96%E7%95%8C%EF%BC%9A%E6%B0%B8%E6%81%86%E3%80%8B%E4%B8%AD%E9%81%B8%E6%93%87%E4%BD%A0%E7%9A%84%E8%A6%8F%E5%89%87) |
| Client version error | Wrong client version | 錯誤的用戶端版本 | [Retail `AUTH_VERSION_MISMATCH` (33848)](https://wago.tools/db2/GlobalStrings?build=12.1.7.71423&locale=zhTW&filter%5BID%5D=33848) |

### Retail client labels

These are exact `GlobalStrings` values from Retail build `12.1.7.71423`. `EXPANSION` (42967) matches `EXPANSION_FILTER_TEXT` in all 11 locales in this build. The zhCN selector displays **内容更新**. **资料片** in the draft glossary names the content generation in running text.

| Locale | `EXPANSION_FILTER_TEXT` (36015) | `VAS_REALM_LABEL` (25857) | `GAME_VERSION_LABEL` (10600) | `LANGUAGE` (9806) | Source |
| --- | --- | --- | --- | --- | --- |
| `enUS` | Expansion | Realm | Version | Language | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=enUS) |
| `deDE` | Erweiterung | Realm | Version | Sprache | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=deDE) |
| `esES` | Expansión | Reino | Versión | Idioma | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=esES) |
| `esMX` | Expansión | Reino | Versión | Idioma | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=esMX) |
| `frFR` | Extension | Royaume | Version | Langue | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=frFR) |
| `itIT` | Espansione | Reame | Versione | Lingua | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=itIT) |
| `koKR` | 확장팩 | 서버 | Version | 언어 | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=koKR) |
| `ptBR` | Expansão | Reino | Versão | Idioma | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=ptBR) |
| `ruRU` | Дополнение | Игровой мир | Версия | Язык | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=ruRU) |
| `zhCN` | 内容更新 | 服务器 | 版本 | 语言 | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=zhCN) |
| `zhTW` | 資料片 | 伺服器 | 版本 | 語言 | [Wago export](https://wago.tools/db2/GlobalStrings/csv?build=12.1.7.71423&locale=zhTW) |

The existing ATT labels for [expansions](../.contrib/.db/shared/lib/Strings/AllTheThings/EXPANSION_FILTERS_PAGE.lua), [phases](../.contrib/.db/shared/lib/Strings/Settings/Phases/PHASES_PAGE.lua), and [patches](../.contrib/.db/shared/lib/Strings/AllTheThings/ADDED_WITH_PATCH_TOOLTIP.lua) give additional context for capitalization and wording in the addon's interface.
