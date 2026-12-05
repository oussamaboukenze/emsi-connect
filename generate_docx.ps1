Add-Type -AssemblyName System.IO.Compression.FileSystem

$buildDir = "$pwd\temp_docx_build"
if (Test-Path $buildDir) { Remove-Item $buildDir -Recurse -Force }
New-Item -ItemType Directory -Path "$buildDir\_rels" -Force | Out-Null
New-Item -ItemType Directory -Path "$buildDir\word\_rels" -Force | Out-Null
New-Item -ItemType Directory -Path "$buildDir\word\media" -Force | Out-Null

Copy-Item "assets\images\schema_flutter_architecture.png" "$buildDir\word\media\image1.png" -Force
Copy-Item "assets\images\emsilogo.jpg" "$buildDir\word\media\image2.jpg" -Force
Copy-Item "outputs\previews\planning.png" "$buildDir\word\media\image3.png" -Force
Copy-Item "assets\images\profil.jpg" "$buildDir\word\media\image4.jpg" -Force

# 1. [Content_Types].xml
$contentTypes = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Default Extension="png" ContentType="image/png"/>
  <Default Extension="jpg" ContentType="image/jpeg"/>
  <Default Extension="jpeg" ContentType="image/jpeg"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
</Types>
'@
[System.IO.File]::WriteAllText("$buildDir\[Content_Types].xml", $contentTypes, [System.Text.Encoding]::UTF8)

# 2. _rels/.rels
$rootRels = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>
'@
[System.IO.File]::WriteAllText("$buildDir\_rels\.rels", $rootRels, [System.Text.Encoding]::UTF8)

# 3. word/_rels/document.xml.rels
$docRels = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/image1.png"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/image2.jpg"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/image3.png"/>
  <Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/image4.jpg"/>
</Relationships>
'@
[System.IO.File]::WriteAllText("$buildDir\word\_rels\document.xml.rels", $docRels, [System.Text.Encoding]::UTF8)

# 4. Helper function to create Word XML
function Esc($str) {
    if ($str -eq $null) { return "" }
    return $str.Replace("&", "&amp;").Replace("<", "&lt;").Replace(">", "&gt;").Replace('"', "&quot;")
}

function P($text, $bold=$false, $italic=$false, $size=22, $color="334155", $align="left", $spaceAfter=120) {
    $bTag = if ($bold) { "<w:b/>" } else { "" }
    $iTag = if ($italic) { "<w:i/>" } else { "" }
    $jcTag = if ($align -ne "left") { "<w:jc w:val=""$align""/>" } else { "" }
    return "<w:p><w:pPr>$jcTag<w:spacing w:after=""$spaceAfter""/></w:pPr><w:r><w:rPr>$bTag$iTag<w:sz w:val=""$size""/><w:color w:val=""$color""/></w:rPr><w:t xml:space=""preserve"">$(Esc $text)</w:t></w:r></w:p>`n"
}

function H1($text) {
    return "<w:p><w:pPr><w:spacing w:before=""320"" w:after=""140""/><w:pBdr><w:bottom w:val=""single"" w:sz=""18"" w:space=""6"" w:color=""00796B""/></w:pBdr></w:pPr><w:r><w:rPr><w:b/><w:sz w:val=""36""/><w:color w:val=""00796B""/></w:rPr><w:t>$(Esc $text)</w:t></w:r></w:p>`n"
}

function H2($text) {
    return "<w:p><w:pPr><w:spacing w:before=""240"" w:after=""100""/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val=""28""/><w:color w:val=""0284C7""/></w:rPr><w:t>$(Esc $text)</w:t></w:r></w:p>`n"
}

function H3($text) {
    return "<w:p><w:pPr><w:spacing w:before=""180"" w:after=""80""/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val=""24""/><w:color w:val=""334155""/></w:rPr><w:t>$(Esc $text)</w:t></w:r></w:p>`n"
}

function Bullet($title, $desc) {
    return "<w:p><w:pPr><w:ind w:left=""400""/><w:spacing w:after=""80""/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val=""22""/><w:color w:val=""00796B""/></w:rPr><w:t xml:space=""preserve"">• $(Esc $title) : </w:t></w:r><w:r><w:rPr><w:sz w:val=""22""/><w:color w:val=""334155""/></w:rPr><w:t>$(Esc $desc)</w:t></w:r></w:p>`n"
}

function CalloutDarija($title, $text) {
    return "<w:p><w:pPr><w:pBdr><w:left w:val=""single"" w:sz=""24"" w:space=""15"" w:color=""8B5CF6""/></w:pBdr><w:shd w:val=""clear" its color=""auto"" w:fill=""F5F3FF""/><w:spacing w:before=""140"" w:after=""140""/><w:ind w:left=""200"" w:right=""200""/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val=""22""/><w:color w:val=""6D28D9""/></w:rPr><w:t xml:space=""preserve"">🇲🇦 $(Esc $title) : </w:t></w:r><w:r><w:rPr><w:sz w:val=""21""/><w:color w:val=""4C1D95""/></w:rPr><w:t>$(Esc $text)</w:t></w:r></w:p>`n"
}

function CodeBox($code) {
    return "<w:p><w:pPr><w:shd w:val=""clear"" w:color=""auto"" w:fill=""F1F5F9""/><w:spacing w:before=""100"" w:after=""100""/><w:ind w:left=""300"" w:right=""300""/></w:pPr><w:r><w:rPr><w:rFonts w:ascii=""Consolas"" w:hAnsi=""Consolas""/><w:sz w:val=""19""/><w:color w:val=""0F172A""/></w:rPr><w:t xml:space=""preserve"">$(Esc $code)</w:t></w:r></w:p>`n"
}

function Img($rId, $cx, $cy, $name, $align="center") {
    $jc = if ($align -ne "left") { "<w:jc w:val=""$align""/>" } else { "" }
    return @"
<w:p>
  <w:pPr>$jc<w:spacing w:before="140" w:after="140"/></w:pPr>
  <w:r>
    <w:drawing>
      <wp:inline distT="0" distB="0" distL="0" distR="0">
        <wp:extent cx="$cx" cy="$cy"/>
        <wp:docPr id="1" name="$name"/>
        <wp:cNvGraphicFramePr>
          <a:graphicFrameLocks noChangeAspect="1"/>
        </wp:cNvGraphicFramePr>
        <a:graphic>
          <a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">
            <pic:pic>
              <pic:nvPicPr>
                <pic:cNvPr id="0" name="$name"/>
                <pic:cNvPicPr/>
              </pic:nvPicPr>
              <pic:blipFill>
                <a:blip r:embed="$rId"/>
                <a:stretch><a:fillRect/></a:stretch>
              </pic:blipFill>
              <pic:spPr>
                <a:xfrm>
                  <a:off x="0" y="0"/>
                  <a:ext cx="$cx" cy="$cy"/>
                </a:xfrm>
                <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
              </pic:spPr>
            </pic:pic>
          </a:graphicData>
        </a:graphic>
      </wp:inline>
    </w:drawing>
  </w:r>
</w:p>
"@
}

# Build Document XML
$xml = New-Object System.Text.StringBuilder
[void]$xml.Append(@'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"
            xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
            xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
            xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
            xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">
<w:body>
'@)

# Header Logo + Univ Info
[void]$xml.Append((Img "rId2" 2200000 950000 "EMSI Logo" "center"))
[void]$xml.Append((P "ÉCOLE MAROCAINE DES SCIENCES DE L'INGÉNIEUR" $true $false 22 "00796B" "center" 40))
[void]$xml.Append((P "Module : Développement Multi-Plateformes (Flutter) — 5ème Année (2026/2027)" $false $true 20 "64748B" "center" 180))

# Document Big Title
[void]$xml.Append((P "GUIDE COMPLET DE RÉVISION — TP1 & TP2" $true $false 38 "0F172A" "center" 60))
[void]$xml.Append((P "Projet d'application mobile « EMSI Connect » — Pr. Aouraghe Ibtissame" $true $false 24 "0284C7" "center" 280))

# INTRO
[void]$xml.Append((H1 "Introduction & Vision Générale"))
[void]$xml.Append((P "Ce document a été spécialement conçu pour vous permettre de réviser avec une approche visuelle et structurée l'ensemble des notions abordées lors des TP1 et TP2. Il détaille l'anatomie d'une application Flutter, la hiérarchie de son arbre de widgets (Widget Tree), les rôles de chaque composant et fournit les réponses exactes aux questions de synthèse et d'oral posées par votre professeure."))

# SECTION 1: INFOGRAPHIE VISUELLE
[void]$xml.Append((H1 "1. L'Infographie Visuelle : Carte Mentale de l'Écran"))
[void]$xml.Append((P "Pour ancrer les notions dans votre mémoire visuelle, l'illustration ci-dessous décompose l'écran de votre application EMSI Connect en reliant chaque zone de l'interface au widget Flutter correspondant :"))

# Infographic Image
[void]$xml.Append((Img "rId1" 5200000 6080000 "Carte Visuelle Flutter TP1 & TP2" "center"))
[void]$xml.Append((P "Figure 1 : Anatomie visuelle d'un écran Flutter (Scaffold, AppBar, Body, Column, Stack, Row et FloatingActionButton)" $false $true 18 "64748B" "center" 200))

[void]$xml.Append((CalloutDarija "Fhemha b d-Darija (Khlassat l-Kharita)" "L-Appli Flutter b7al l-bni : main() w runApp() homa ssawaret li kaych3lo l-moteur. MaterialApp hiya l-enveloppe li fiha l-alwan w l-rules dial Material Design. Scaffold howa l-carcasse d l-page (fih l-AppBar lfoq, l-Body lwest, w l-bouton lte7t). Wst l-body, kan7etto Column bach nrettebo verticalement, w wstha kandiro Stack (sandwich) w Row (ster) b Expanded bach nferqo l-espace 50%/50%."))

# SECTION 2: LES FONDATIONS
[void]$xml.Append((H1 "2. Les Fondations : Du Démarrage au Scaffold (TP1)"))
[void]$xml.Append((P "Lors du TP1 (« Première interface Flutter »), l'objectif principal était de comprendre comment une application démarre et comment s'organise l'ossature visuelle d'un écran standard."))

[void]$xml.Append((H2 "2.1. main() et runApp()"))
[void]$xml.Append((Bullet "main()" "Point d'entrée du programme Dart exécuté automatiquement au lancement de l'application sur le téléphone."))
[void]$xml.Append((Bullet "runApp(Widget app)" "Fonction du framework Flutter qui prend le widget racine (MyApp) et l'attache au moteur de rendu graphique (l'arbre de widgets)."))
[void]$xml.Append((CodeBox "void main() { runApp(const MyApp()); }"))

[void]$xml.Append((H2 "2.2. MaterialApp : La Configuration Globale"))
[void]$xml.Append((P "MaterialApp est le composant suprême qui encapsule toute l'application. On ne le déclare QU'UNE SEULE FOIS dans tout le projet (au niveau de main.dart)."))
[void]$xml.Append((Bullet "title" "Titre système utilisé par le gestionnaire de tâches d'Android ou iOS."))
[void]$xml.Append((Bullet "theme" "Définit les thèmes graphiques communs (ThemeData, Material 3, ColorScheme.fromSeed)."))
[void]$xml.Append((Bullet "home" "Le widget qui constitue la première page affichée au lancement (ex. const HomePage() ou LoginPage())."))

[void]$xml.Append((H2 "2.3. Scaffold : Le Squelette Visuel de l'Écran"))
[void]$xml.Append((P "Scaffold fournit la structure visuelle de base d'une page conforme aux normes Material Design :"))
[void]$xml.Append((Bullet "appBar" "Barre d'application supérieure (titre centré, icône de navigation ou bouton d'action à droite comme la cloche de notification)."))
[void]$xml.Append((Bullet "body" "Le corps principal de l'écran. Attention : la propriété body ne reçoit qu'UN SEUL widget racine ! Pour y mettre plusieurs éléments, on doit lui passer un widget d'organisation comme Column."))
[void]$xml.Append((Bullet "floatingActionButton" "Bouton d'action circulaire flottant en bas à droite de l'écran (ex. bouton « + »)."))
[void]$xml.Append((Bullet "drawer" "Tiroir latéral coulissant depuis la gauche pour le menu de navigation."))

[void]$xml.Append((H2 "2.4. StatelessWidget vs StatefulWidget"))
[void]$xml.Append((Bullet "StatelessWidget" "Widget immuable dont l'état ne change jamais au cours de l'exécution. Son interface est construite une fois par build(). Exemple : titre, logo, écran d'accueil statique du TP1."))
[void]$xml.Append((Bullet "StatefulWidget" "Widget possédant un objet State associé capable de conserver des valeurs modifiables dans le temps (ex. formulaire, case à cocher, switch)."))

# SECTION 3: MISE EN PAGE & LAYOUT
[void]$xml.Append((H1 "3. Organisation des Widgets & Mise en Page Avancée (TP2)"))
[void]$xml.Append((P "Dans le TP2 (« Mise en page et écran Profil »), vous avez approfondi la gestion de l'espace, la superposition d'éléments et les boîtes décorées."))

[void]$xml.Append((H2 "3.1. Row et Column : Deux Directions Orthogonales"))
[void]$xml.Append((Bullet "Column" "Organise ses enfants verticalement de haut en bas. Axe principal = Vertical, axe transversal = Horizontal."))
[void]$xml.Append((Bullet "Row" "Organise ses enfants horizontalement côte à côte. Axe principal = Horizontal, axe transversal = Vertical."))
[void]$xml.Append((Bullet "children: [...]" "Ces deux widgets reçoivent une LISTE de widgets (contrairement à Container ou Center qui reçoivent un child unique)."))

[void]$xml.Append((H2 "3.2. Le Risque de Débordement & SingleChildScrollView"))
[void]$xml.Append((P "Une Column seule ne gère pas le défilement. Si le contenu dépasse la hauteur disponible, Flutter déclenche l'erreur « RenderFlex overflowed by X pixels »."))
[void]$xml.Append((P "Solution : Envelopper la Column dans un SingleChildScrollView. Cela transforme la page en zone défilante lorsque la hauteur d'écran est insuffisante."))

[void]$xml.Append((H2 "3.3. Expanded vs Flexible (fit: FlexFit.loose)"))
[void]$xml.Append((Bullet "Expanded" "Force son enfant à occuper TOUT l'espace disponible sur l'axe principal. Si l'on place deux Expanded dans une Row, ils se partagent la largeur équitablement (50% / 50%), quelle que soit la taille de l'écran."))
[void]$xml.Append((Bullet "Propriété flex" "Permet de définir des proportions. Si le premier élément a flex: 2 et le second flex: 1, le premier reçoit deux fois plus d'espace que le second (soit 2/3 et 1/3)."))
[void]$xml.Append((Bullet "Flexible" "Permet à l'élément de s'étendre mais sans le forcer à occuper tout l'espace s'il n'en a pas besoin."))

[void]$xml.Append((H2 "3.4. Stack : La Superposition en Profondeur (Sandwich)"))
[void]$xml.Append((P "Contrairement à Row ou Column qui placent les éléments côte à côte ou les uns sous les autres, le widget Stack dispose ses enfants les uns au-dessus des autres sur l'axe Z (profondeur) :"))
[void]$xml.Append((Bullet "1er enfant de la liste children" "Est dessiné en arrière-plan (ex. le bandeau bleu rectangulaire)."))
[void]$xml.Append((Bullet "2e enfant" "Est dessiné par-dessus le premier (ex. le CircleAvatar contenant la photo de profil)."))
[void]$xml.Append((Bullet "Align / Positioned" "Permet de positionner précisément l'élément superposé (ex. Align(alignment: Alignment.bottomCenter))."))
[void]$xml.Append((Bullet "Règle clé du TP2" "On place le Stack dans un SizedBox(height: 150) afin d'attribuer une hauteur fixe et stable à la zone du bandeau."))

[void]$xml.Append((H2 "3.5. Container, BoxDecoration, Padding et SizedBox"))
[void]$xml.Append((Bullet "Container" "Widget tout-en-un servant à dimensionner (width, height), marger (padding, margin) et décorer."))
[void]$xml.Append((Bullet "BoxDecoration" "Permet de personnaliser l'apparence du Container : couleur de fond (color), coins arrondis (borderRadius: BorderRadius.circular(12)), et bordures (border: Border.all(...))."))
[void]$xml.Append((Bullet "Padding" "Ajoute un espace intérieur entre la bordure et le contenu (ex. EdgeInsets.all(16))."))
[void]$xml.Append((Bullet "SizedBox" "Crée un espace vide précis (ex. SizedBox(height: 12) entre deux textes, ou SizedBox(width: 10) entre une icône et son libellé). C'est plus performant et plus léger qu'un Container pour un simple espacement."))

[void]$xml.Append((CalloutDarija "Fhemha b d-Darija (Stack & Expanded)" "Stack fker fiha b7al sandwich : l-khobza l-te7taniya hiya l-bandeau l-azraq, w l-farmaj foqha howa la photo d profil ! W Expanded fker fiha b7al melli katqsem chi pizza b les parts mteqaddin : bjouj Expanded f Row kayakhdo 50% / 50% b l-3del w makaykhelliwech l-écran idebordi."))

# SECTION 4: QUESTIONS D'ORAL & EXAMEN
[void]$xml.Append((H1 "4. Banque de Questions d'Examen & Réponses Idéales"))
[void]$xml.Append((P "Voici les questions exactes tirées des énoncés des TP1 et TP2 rédigés par Pr. Aouraghe, avec la formulation technique optimale à donner à l'oral ou sur copie :"))

$qa = @(
  @("Quel est le rôle de runApp() ?", "runApp() est une fonction du framework Flutter qui reçoit le widget racine de l'application et l'attache à l'arbre des widgets pour l'afficher à l'écran."),
  @("Quelle est la différence entre MaterialApp et Scaffold ?", "MaterialApp est le widget de configuration globale de l'application (thème Material Design, titre système, routes). Scaffold fournit la structure visuelle de base d'une page individuelle (appBar, body, floatingActionButton, drawer)."),
  @("Pourquoi la propriété body ne reçoit-elle qu'un seul widget ?", "La propriété body attend un unique widget racine. Pour organiser plusieurs éléments à l'écran, on lui passe un widget de composition capable de recevoir une liste d'enfants, comme Column, Row ou ListView."),
  @("Quelle différence existe-t-il entre child et children ?", "child attend un seul widget (utilisé dans Center, Padding, Expanded, Container). children attend une liste ordonnée de widgets (List<Widget>) comme dans Column, Row ou ListView."),
  @("Quelle différence existe-t-il entre Icon et IconButton ?", "Icon est un composant purement visuel et statique sans comportement interactif. IconButton est un bouton cliquable qui déclenche une action via sa fonction callback onPressed."),
  @("Deux Container de largeur 200 sont placés dans une Row sur un écran de 360 px. Que se passe-t-il et comment corriger ?", "200 + 200 = 400 px, ce qui dépasse la largeur disponible de 360 px. Flutter lève une exception de débordement (RenderFlex overflowed by 40 pixels). Pour corriger, on entoure chaque Container d'un widget Expanded pour répartir l'espace équitablement sans dépassement."),
  @("Quel est le rôle de Expanded dans une Row ?", "Expanded force son widget enfant à occuper tout l'espace disponible restant le long de l'axe principal de la Row."),
  @("Quelle différence entre Expanded et Flexible (fit: FlexFit.loose) ?", "Expanded force l'enfant à remplir tout l'espace restant, tandis que Flexible avec FlexFit.loose lui permet d'occuper au maximum cet espace tout en lui laissant la liberté de rester plus petit s'il n'en a pas besoin."),
  @("Pourquoi place-t-on le Stack dans un SizedBox de hauteur définie ?", "Par défaut, un Stack prend la taille de ses enfants non positionnés. Le placer dans un SizedBox(height: 150) impose une hauteur fixe et maîtrisée à la zone du bandeau supérieur."),
  @("Pourquoi SingleChildScrollView est-il conservé sur la page de profil ?", "Parce qu'une Column ne défile pas automatiquement. SingleChildScrollView évite les erreurs de débordement sur petits écrans ou lors de la rotation de l'appareil en rendant la colonne défilable."),
  @("Pourquoi ne peut-on pas encore ouvrir le profil au clic dans le TP2 ?", "Parce qu'au stade du TP2, le mécanisme de routage et de navigation (Navigator.push) n'a pas encore été raccordé aux callbacks onTap des rubriques (il sera introduit au TP5).")
)

$i = 1
foreach ($item in $qa) {
    [void]$xml.Append((H3 "Q$i : $($item[0])"))
    [void]$xml.Append((P "Réponse modèle : $($item[1])" $false $false 22 "0F172A" "left" 140))
    $i++
}

# SECTION 5: FICHE MÉMO
[void]$xml.Append((H1 "5. Fiche Mémo Récapitulative"))
[void]$xml.Append((P "Tableau de synthèse des widgets fondamentaux de Flutter à mémoriser pour les TP1 et TP2 :"))

$tableData = @(
  @("Widget", "Rôle principal", "Propriété clé"),
  @("MaterialApp", "Conteneur racine et configuration globale", "home, theme, title"),
  @("Scaffold", "Structure visuelle de base d'une page", "appBar, body, floatingActionButton, drawer"),
  @("Column", "Disposition verticale de haut en bas", "children: [...], mainAxisAlignment"),
  @("Row", "Disposition horizontale côte à côte", "children: [...], crossAxisAlignment"),
  @("SingleChildScrollView", "Rend son enfant défilant", "child (généralement Padding ou Column)"),
  @("Expanded", "Attribue l'espace libre dans Row/Column", "child, flex"),
  @("Stack", "Superpose des éléments en profondeur (Z)", "children: [...], alignment"),
  @("Align / Positioned", "Positionne un enfant dans un Stack", "alignment, top, bottom, left, right"),
  @("Container", "Boîte rectangulaire multi-usages", "width, height, decoration, padding"),
  @("BoxDecoration", "Personnalisation visuelle du Container", "color, borderRadius, border"),
  @("Padding", "Marge intérieure autour d'un widget", "padding: EdgeInsets.all(...)"),
  @("SizedBox", "Espace vide ou dimensionnement précis", "width, height")
)

# Render Table in Word
[void]$xml.Append("<w:tbl><w:tblPr><w:tblW w:w=""5000"" w:type=""pct""/><w:tblBorders><w:top w:val=""single"" w:sz=""8"" w:space=""0"" w:color=""CBD5E1""/><w:left w:val=""none""/><w:bottom w:val=""single"" w:sz=""8"" w:space=""0"" w:color=""CBD5E1""/><w:right w:val=""none""/><w:insideH w:val=""single"" w:sz=""4"" w:space=""0"" w:color=""E2E8F0""/><w:insideV w:val=""none""/></w:tblBorders></w:tblPr>`n")

$isFirstRow = $true
foreach ($row in $tableData) {
    [void]$xml.Append("<w:tr>`n")
    foreach ($col in $row) {
        $shd = if ($isFirstRow) { "<w:shd w:val=""clear"" w:color=""auto"" w:fill=""00796B""/>" } else { "" }
        $txtColor = if ($isFirstRow) { "FFFFFF" } else { "1E293B" }
        $isBold = if ($isFirstRow) { "<w:b/>" } else { "" }
        [void]$xml.Append("<w:tc><w:tcPr>$shd<w:tcMar><w:top w:w=""120"" w:type=""dxa""/><w:bottom w:w=""120"" w:type=""dxa""/><w:left w:w=""140"" w:type=""dxa""/><w:right w:w=""140"" w:type=""dxa""/></w:tcMar></w:tcPr><w:p><w:r><w:rPr>$isBold<w:sz w:val=""20""/><w:color w:val=""$txtColor""/></w:rPr><w:t>$(Esc $col)</w:t></w:r></w:p></w:tc>`n")
    }
    [void]$xml.Append("</w:tr>`n")
    $isFirstRow = $false
}
[void]$xml.Append("</w:tbl>`n")

# Footer Note
[void]$xml.Append((P " " $false $false 20 "000000" "left" 200))
[void]$xml.Append((P "Document réalisé pour les étudiants de l'EMSI — Module Développement Multi-Plateformes (Flutter) — Année Universitaire 2026/2027" $false $true 18 "94A3B8" "center" 100))

# Close body
[void]$xml.Append(@'
  <w:sectPr>
    <w:pgSz w:w="11906" w:h="16838"/>
    <w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/>
  </w:sectPr>
</w:body>
</w:document>
'@)

[System.IO.File]::WriteAllText("$buildDir\word\document.xml", $xml.ToString(), [System.Text.Encoding]::UTF8)

# 5. Zip into .docx
$targetDocx = "$pwd\EMSI_Connect_Guide_Revision_TP1_TP2.docx"
if (Test-Path $targetDocx) { Remove-Item $targetDocx -Force }
[System.IO.Compression.ZipFile]::CreateFromDirectory($buildDir, $targetDocx)
Remove-Item $buildDir -Recurse -Force
Remove-Item "generate_docx.ps1" -Force -ErrorAction SilentlyContinue

Write-Output "SUCCESS: $targetDocx created!"
