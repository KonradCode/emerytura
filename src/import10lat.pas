unit import10lat;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;

type
  TImportWiersz10Lat = record
    Okres: string;
    Pensja: Currency;
  end;

  TImportWiersz10LatArray = array of TImportWiersz10Lat;

function TryParseKwotaImport(const S: string; out Kwota: Currency): Boolean;
function WczytajPensje10LatZPliku(const SciezkaPliku: string;
  out Wiersze: TImportWiersz10LatArray; out Blad: string): Boolean;
function ZapiszSzablon10LatCSV(const SciezkaPliku: string; out Blad: string): Boolean;

implementation

uses
  Laz2_DOM, Laz2_XMLRead, LConvEncoding, Zipper, Funkcje
  {$IFDEF WINDOWS}, ActiveX, ComObj, Variants{$ENDIF};

type
  TStringMatrix = array of TStringArray;

  TXLSXMemEntry = record
    Nazwa: string;
    Strumien: TMemoryStream;
  end;

  TXLSXExtractor = class
  private
    fSciezkaPliku: string;
    fWpisy: array of TXLSXMemEntry;
    procedure OnOpenInput(Sender: TObject; var AStream: TStream);
    procedure OnCloseInput(Sender: TObject; var AStream: TStream);
    procedure OnCreateOut(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
    procedure OnDoneOut(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
  public
    constructor Create(const ASciezkaPliku: string);
    destructor Destroy; override;
    function PobierzStrumien(const ANazwa: string): TMemoryStream;
    function RozpakujWybrane(const Nazwy: array of string; out Blad: string): Boolean;
  end;

function NormalizujNazweZip(const S: string): string;
begin
  Result := LowerCase(StringReplace(Trim(S), '\', '/', [rfReplaceAll]));
  while (Result <> '') and (Result[1] = '/') do
    Delete(Result, 1, 1);
end;

{ TXLSXExtractor }

constructor TXLSXExtractor.Create(const ASciezkaPliku: string);
begin
  fSciezkaPliku := ASciezkaPliku;
  fWpisy := nil;
end;

destructor TXLSXExtractor.Destroy;
var
  i: Integer;
begin
  for i := 0 to High(fWpisy) do
    FreeAndNil(fWpisy[i].Strumien);
  fWpisy := nil;
  inherited Destroy;
end;

procedure TXLSXExtractor.OnOpenInput(Sender: TObject; var AStream: TStream);
begin
  if Sender <> nil then ;
  AStream := TFileStream.Create(fSciezkaPliku, fmOpenRead or fmShareDenyNone);
end;

procedure TXLSXExtractor.OnCloseInput(Sender: TObject; var AStream: TStream);
begin
  if Sender <> nil then ;
  FreeAndNil(AStream);
end;

procedure TXLSXExtractor.OnCreateOut(Sender: TObject; var AStream: TStream;
  AItem: TFullZipFileEntry);
begin
  if (Sender <> nil) and (AItem <> nil) then ;
  AStream := TMemoryStream.Create;
end;

procedure TXLSXExtractor.OnDoneOut(Sender: TObject; var AStream: TStream;
  AItem: TFullZipFileEntry);
var
  Idx: Integer;
  Nazwa: string;
begin
  if Sender <> nil then ;
  if not (AStream is TMemoryStream) then
  begin
    FreeAndNil(AStream);
    Exit;
  end;

  Nazwa := NormalizujNazweZip(AItem.ArchiveFileName);
  AStream.Position := 0;
  Idx := Length(fWpisy);
  SetLength(fWpisy, Idx + 1);
  fWpisy[Idx].Nazwa := Nazwa;
  fWpisy[Idx].Strumien := TMemoryStream(AStream);
end;

function TXLSXExtractor.PobierzStrumien(const ANazwa: string): TMemoryStream;
var
  i: Integer;
  Cel: string;
begin
  Result := nil;
  Cel := NormalizujNazweZip(ANazwa);
  for i := 0 to High(fWpisy) do
  begin
    if fWpisy[i].Nazwa = Cel then
    begin
      fWpisy[i].Strumien.Position := 0;
      Exit(fWpisy[i].Strumien);
    end;
  end;
end;

function TXLSXExtractor.RozpakujWybrane(const Nazwy: array of string;
  out Blad: string): Boolean;
var
  UnZipper: TUnZipper;
  Lista: TStringList;
  i, j: Integer;
  Znalezione, Cel: string;
begin
  Result := False;
  Blad := '';
  UnZipper := TUnZipper.Create;
  Lista := TStringList.Create;
  try
    UnZipper.FileName := fSciezkaPliku;
    UnZipper.UseUTF8 := True;
    UnZipper.OnOpenInputStream := @OnOpenInput;
    UnZipper.OnCloseInputStream := @OnCloseInput;
    UnZipper.OnCreateStream := @OnCreateOut;
    UnZipper.OnDoneStream := @OnDoneOut;
    try
      UnZipper.Examine;
      for i := 0 to UnZipper.Entries.Count - 1 do
      begin
        Znalezione := NormalizujNazweZip(UnZipper.Entries[i].ArchiveFileName);
        for j := Low(Nazwy) to High(Nazwy) do
        begin
          Cel := NormalizujNazweZip(Nazwy[j]);
          if (Cel <> '') and (Znalezione = Cel) and (PobierzStrumien(Cel) = nil) then
          begin
            Lista.Add(UnZipper.Entries[i].ArchiveFileName);
            Break;
          end;
        end;
      end;

      if Lista.Count > 0 then
        UnZipper.UnZipFiles(Lista);
      Result := True;
    except
      on E: Exception do
        Blad := 'Błąd odczytu archiwum XLSX: ' + E.Message;
    end;
  finally
    Lista.Free;
    UnZipper.Free;
  end;
end;

function LocalTagName(const S: string): string;
var
  P: Integer;
begin
  P := Pos(':', S);
  if P > 0 then
    Result := Copy(S, P + 1, MaxInt)
  else
    Result := S;
end;

function FindFirstChildByTag(Parent: TDOMNode; const TagName: string): TDOMElement;
var
  Child: TDOMNode;
begin
  Result := nil;
  if Parent = nil then
    Exit;
  Child := Parent.FirstChild;
  while Child <> nil do
  begin
    if (Child.NodeType = ELEMENT_NODE) and (LocalTagName(Child.NodeName) = TagName) then
      Exit(TDOMElement(Child));
    Child := Child.NextSibling;
  end;
end;

function CollectTextFromNode(Node: TDOMNode): string;
var
  Child: TDOMNode;
begin
  Result := '';
  if Node = nil then
    Exit;
  if Node.NodeType in [TEXT_NODE, CDATA_SECTION_NODE] then
    Exit(Node.NodeValue);
  Child := Node.FirstChild;
  while Child <> nil do
  begin
    Result := Result + CollectTextFromNode(Child);
    Child := Child.NextSibling;
  end;
end;

function CollectSharedItemText(SiNode: TDOMNode): string;
var
  Child: TDOMNode;
  Tag: string;
begin
  Result := '';
  if SiNode = nil then
    Exit;
  Child := SiNode.FirstChild;
  while Child <> nil do
  begin
    if Child.NodeType = ELEMENT_NODE then
    begin
      Tag := LocalTagName(Child.NodeName);
      if Tag = 't' then
        Result := Result + CollectTextFromNode(Child)
      else if Tag = 'r' then
        Result := Result + CollectSharedItemText(Child);
    end;
    Child := Child.NextSibling;
  end;
end;

function ParseColIndexFromRef(const Ref: string): Integer;
var
  i: Integer;
  Ch: Char;
begin
  Result := 0;
  for i := 1 to Length(Ref) do
  begin
    Ch := UpCase(Ref[i]);
    if (Ch >= 'A') and (Ch <= 'Z') then
      Result := Result * 26 + (Ord(Ch) - Ord('A') + 1)
    else
      Break;
  end;
  Dec(Result);
end;

function TryParseKwotaImport(const S: string; out Kwota: Currency): Boolean;
var
  Clean, NumStr, Suffix: string;
  i, DotCount, CommaCount, LastDot, LastComma, DecSepPos: Integer;
  HasDigit, HasExp: Boolean;
  FS: TFormatSettings;
  ValFloat: Double;
  Ch: Char;
begin
  Kwota := 0;
  Clean := Trim(S);
  if Clean = '' then
    Exit(False);

  // Usuń spacje i znaki białe (w tym twardą spację UTF-8 C2 A0 i cienką spację E2 80 89)
  Clean := StringReplace(Clean, #$C2#$A0, '', [rfReplaceAll]);
  Clean := StringReplace(Clean, #$E2#$80#$89, '', [rfReplaceAll]);
  Clean := StringReplace(Clean, ' ', '', [rfReplaceAll]);
  Clean := StringReplace(Clean, #9, '', [rfReplaceAll]);

  // Usuń końcowe / występujące oznaczenia waluty
  Clean := StringReplace(Clean, 'PLN', '', [rfReplaceAll, rfIgnoreCase]);
  Clean := StringReplace(Clean, 'zł', '', [rfReplaceAll, rfIgnoreCase]);
  Clean := StringReplace(Clean, 'ZŁ', '', [rfReplaceAll]);
  Clean := StringReplace(Clean, 'zl', '', [rfReplaceAll, rfIgnoreCase]);
  Clean := Trim(Clean);

  if Clean = '' then
    Exit(False);

  DotCount := 0;
  CommaCount := 0;
  LastDot := 0;
  LastComma := 0;
  HasDigit := False;
  HasExp := False;

  for i := 1 to Length(Clean) do
  begin
    Ch := Clean[i];
    if Ch in ['0'..'9'] then
      HasDigit := True
    else if Ch = '.' then
    begin
      Inc(DotCount);
      LastDot := i;
    end
    else if Ch = ',' then
    begin
      Inc(CommaCount);
      LastComma := i;
    end
    else if Ch in ['e', 'E'] then
    begin
      if (i = 1) or HasExp then
        Exit(False);
      HasExp := True;
    end
    else if Ch in ['+', '-'] then
    begin
      if (i > 1) and (not (Clean[i - 1] in ['e', 'E'])) then
        Exit(False);
    end
    else
      Exit(False);
  end;

  if not HasDigit then
    Exit(False);

  NumStr := Clean;
  if (DotCount > 0) and (CommaCount > 0) then
  begin
    // Oba separatory: ostatni traktujemy jako dziesiętny, drugi jako tysięczny
    if LastComma > LastDot then
    begin
      NumStr := StringReplace(NumStr, '.', '', [rfReplaceAll]);
      NumStr := StringReplace(NumStr, ',', '.', [rfReplaceAll]);
    end
    else
      NumStr := StringReplace(NumStr, ',', '', [rfReplaceAll]);
  end
  else if CommaCount > 1 then
  begin
    DecSepPos := LastComma;
    Suffix := Copy(Clean, DecSepPos + 1, MaxInt);
    NumStr := '';
    for i := 1 to Length(Clean) do
    begin
      if Clean[i] = ',' then
      begin
        if (i = DecSepPos) and ((Length(Suffix) = 1) or (Length(Suffix) = 2)) then
          NumStr := NumStr + '.';
      end
      else
        NumStr := NumStr + Clean[i];
    end;
  end
  else if DotCount > 1 then
  begin
    DecSepPos := LastDot;
    Suffix := Copy(Clean, DecSepPos + 1, MaxInt);
    NumStr := '';
    for i := 1 to Length(Clean) do
    begin
      if Clean[i] = '.' then
      begin
        if (i = DecSepPos) and ((Length(Suffix) = 1) or (Length(Suffix) = 2)) then
          NumStr := NumStr + '.';
      end
      else
        NumStr := NumStr + Clean[i];
    end;
  end
  else if CommaCount = 1 then
    NumStr := StringReplace(NumStr, ',', '.', [rfReplaceAll]);

  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  FS.ThousandSeparator := #0;
  if not TryStrToFloat(NumStr, ValFloat, FS) then
    Exit(False);

  if (ValFloat < -1E12) or (ValFloat > 1E12) then
    Exit(False);

  Kwota := RoundTax(ValFloat * 100) / 100.0;
  Result := True;
end;

function WczytajPlikTekstowyJakoUTF8(const SciezkaPliku: string; out Tekst: string): Boolean;
var
  FS: TFileStream;
  Raw: RawByteString;
  Enc: string;
  Converted: Boolean;
  WStr: UnicodeString;
  i, CountW: Integer;
  P: PByte;
begin
  Result := False;
  Tekst := '';
  FS := TFileStream.Create(SciezkaPliku, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Raw, FS.Size);
    if FS.Size > 0 then
      FS.ReadBuffer(Raw[1], FS.Size);
  finally
    FS.Free;
  end;

  if Raw = '' then
    Exit(True);

  // Obsługa UTF-8 BOM
  if (Length(Raw) >= 3) and (Raw[1] = #$EF) and (Raw[2] = #$BB) and (Raw[3] = #$BF) then
  begin
    Delete(Raw, 1, 3);
    Tekst := Raw;
    Exit(True);
  end;

  // Obsługa UTF-16 LE BOM (częsty eksport "Unicode Text" z Excela)
  if (Length(Raw) >= 2) and (Raw[1] = #$FF) and (Raw[2] = #$FE) then
  begin
    CountW := (Length(Raw) - 2) div 2;
    SetLength(WStr, CountW);
    P := @Raw[3];
    for i := 1 to CountW do
    begin
      WStr[i] := WideChar(P[0] or (Word(P[1]) shl 8));
      Inc(P, 2);
    end;
    Tekst := UTF8Encode(WStr);
    Exit(True);
  end;

  // Obsługa UTF-16 BE BOM
  if (Length(Raw) >= 2) and (Raw[1] = #$FE) and (Raw[2] = #$FF) then
  begin
    CountW := (Length(Raw) - 2) div 2;
    SetLength(WStr, CountW);
    P := @Raw[3];
    for i := 1 to CountW do
    begin
      WStr[i] := WideChar((Word(P[0]) shl 8) or P[1]);
      Inc(P, 2);
    end;
    Tekst := UTF8Encode(WStr);
    Exit(True);
  end;

  Enc := GuessEncoding(Raw);
  if (Enc = EncodingUTF8) or (Enc = EncodingUTF8BOM) then
    Tekst := Raw
  else
  begin
    // Domyślnie dla polskich plików Excela bez BOM zakładamy CP1250
    Tekst := ConvertEncodingToUTF8(Raw, EncodingCP1250, Converted);
    if not Converted then
      Tekst := CP1250ToUTF8(Raw);
  end;
  Result := True;
end;

function WykryjSeparatorCSV(const Linie: TStringList): Char;
var
  i, j, MaxSprawdz: Integer;
  Linia: string;
  InQuotes: Boolean;
  LiczSrednik, LiczTab, LiczPipe, LiczPrzecinek: Integer;
  LiczbaWygladaNaJednaKwote: Boolean;
  DummyKwota: Currency;
begin
  LiczSrednik := 0;
  LiczTab := 0;
  LiczPipe := 0;
  LiczPrzecinek := 0;
  LiczbaWygladaNaJednaKwote := True;

  MaxSprawdz := Linie.Count - 1;
  if MaxSprawdz > 25 then
    MaxSprawdz := 25;

  for i := 0 to MaxSprawdz do
  begin
    Linia := Trim(Linie[i]);
    if Linia = '' then
      Continue;

    InQuotes := False;
    for j := 1 to Length(Linia) do
    begin
      if Linia[j] = '"' then
        InQuotes := not InQuotes
      else if not InQuotes then
      begin
        case Linia[j] of
          ';': Inc(LiczSrednik);
          #9: Inc(LiczTab);
          '|': Inc(LiczPipe);
          ',': Inc(LiczPrzecinek);
        end;
      end;
    end;

    if (Pos(',', Linia) > 0) and (not TryParseKwotaImport(Linia, DummyKwota)) then
      LiczbaWygladaNaJednaKwote := False;
  end;

  if LiczSrednik > 0 then
    Exit(';');
  if LiczTab > 0 then
    Exit(#9);
  if LiczPipe > 0 then
    Exit('|');
  if (LiczPrzecinek > 0) and (not LiczbaWygladaNaJednaKwote) then
    Exit(',');
  Result := ';';
end;

function RozbijLinieCSV(const Linia: string; Sep: Char): TStringArray;
var
  i, Count: Integer;
  InQuotes: Boolean;
  Cur: string;
  Ch: Char;
begin
  Result := nil;
  if Linia = '' then
    Exit;

  Count := 0;
  Cur := '';
  InQuotes := False;
  i := 1;
  while i <= Length(Linia) do
  begin
    Ch := Linia[i];
    if Ch = '"' then
    begin
      if InQuotes and (i < Length(Linia)) and (Linia[i + 1] = '"') then
      begin
        Cur := Cur + '"';
        Inc(i);
      end
      else
        InQuotes := not InQuotes;
    end
    else if (Ch = Sep) and (not InQuotes) then
    begin
      SetLength(Result, Count + 1);
      Result[Count] := Trim(Cur);
      Inc(Count);
      Cur := '';
    end
    else
      Cur := Cur + Ch;
    Inc(i);
  end;

  SetLength(Result, Count + 1);
  Result[Count] := Trim(Cur);
end;

function WczytajCSV(const SciezkaPliku: string; out Tabela: TStringMatrix;
  out Blad: string): Boolean;
var
  Tekst: string;
  Linie: TStringList;
  Sep: Char;
  i, RowIdx: Integer;
begin
  Result := False;
  Tabela := nil;
  Blad := '';

  try
    if not WczytajPlikTekstowyJakoUTF8(SciezkaPliku, Tekst) then
    begin
      Blad := 'Nie udało się odczytać pliku CSV.';
      Exit;
    end;
  except
    on E: Exception do
    begin
      Blad := 'Błąd odczytu pliku: ' + E.Message;
      Exit;
    end;
  end;

  Linie := TStringList.Create;
  try
    Linie.Text := Tekst;
    if Linie.Count = 0 then
    begin
      Blad := 'Wybrany plik jest pusty.';
      Exit;
    end;

    Sep := WykryjSeparatorCSV(Linie);
    SetLength(Tabela, Linie.Count);
    RowIdx := 0;
    for i := 0 to Linie.Count - 1 do
    begin
      if Trim(Linie[i]) = '' then
        Continue;
      Tabela[RowIdx] := RozbijLinieCSV(Linie[i], Sep);
      Inc(RowIdx);
    end;
    SetLength(Tabela, RowIdx);
    Result := True;
  finally
    Linie.Free;
  end;
end;

function RozwiazSciezkeArkuszaXLSX(Extractor: TXLSXExtractor): string;
var
  WbStream, RelsStream: TMemoryStream;
  WbDoc, RelsDoc: TXMLDocument;
  SheetsNode, SheetNode, RelNode: TDOMNode;
  FirstRelId, Target, BaseDir: string;
begin
  Result := 'xl/worksheets/sheet1.xml';
  WbStream := Extractor.PobierzStrumien('xl/workbook.xml');
  RelsStream := Extractor.PobierzStrumien('xl/_rels/workbook.xml.rels');
  if (WbStream = nil) or (RelsStream = nil) then
    Exit;

  WbDoc := nil;
  RelsDoc := nil;
  try
    ReadXMLFile(WbDoc, WbStream);
    ReadXMLFile(RelsDoc, RelsStream);

    FirstRelId := '';
    SheetsNode := FindFirstChildByTag(WbDoc.DocumentElement, 'sheets');
    if SheetsNode <> nil then
    begin
      SheetNode := SheetsNode.FirstChild;
      while SheetNode <> nil do
      begin
        if (SheetNode.NodeType = ELEMENT_NODE) and (LocalTagName(SheetNode.NodeName) = 'sheet') then
        begin
          FirstRelId := TDOMElement(SheetNode).GetAttribute('r:id');
          if FirstRelId = '' then
            FirstRelId := TDOMElement(SheetNode).GetAttribute('id');
          Break;
        end;
        SheetNode := SheetNode.NextSibling;
      end;
    end;

    if (FirstRelId <> '') and (RelsDoc.DocumentElement <> nil) then
    begin
      RelNode := RelsDoc.DocumentElement.FirstChild;
      while RelNode <> nil do
      begin
        if (RelNode.NodeType = ELEMENT_NODE) and (LocalTagName(RelNode.NodeName) = 'Relationship') then
        begin
          if TDOMElement(RelNode).GetAttribute('Id') = FirstRelId then
          begin
            Target := StringReplace(TDOMElement(RelNode).GetAttribute('Target'), '\', '/', [rfReplaceAll]);
            if Target <> '' then
            begin
              if Target[1] = '/' then
                Result := Copy(Target, 2, MaxInt)
              else
              begin
                BaseDir := 'xl/';
                if Pos('xl/', LowerCase(Target)) = 1 then
                  Result := Target
                else
                  Result := BaseDir + Target;
              end;
            end;
            Break;
          end;
        end;
        RelNode := RelNode.NextSibling;
      end;
    end;
  except
    Result := 'xl/worksheets/sheet1.xml';
  end;
  WbDoc.Free;
  RelsDoc.Free;
end;

function WczytajXLSX(const SciezkaPliku: string; out Tabela: TStringMatrix;
  out Blad: string): Boolean;
var
  Extractor: TXLSXExtractor;
  SharedStream, SheetStream: TMemoryStream;
  SharedDoc, SheetDoc: TXMLDocument;
  SharedStrings: TStringArray;
  Node, RowNode, CellNode, ValNode, IsNode: TDOMNode;
  SheetData: TDOMElement;
  SheetPath, CellRef, CellType, RawVal, CellVal: string;
  i, CountSS, RowIdx, ColIdx, MaxCol, IdxSS: Integer;
begin
  Result := False;
  Tabela := nil;
  Blad := '';

  Extractor := TXLSXExtractor.Create(SciezkaPliku);
  try
    if not Extractor.RozpakujWybrane(
      ['xl/workbook.xml', 'xl/_rels/workbook.xml.rels', 'xl/sharedStrings.xml'], Blad) then
      Exit;

    SheetPath := RozwiazSciezkeArkuszaXLSX(Extractor);
    if not Extractor.RozpakujWybrane([SheetPath], Blad) then
      Exit;

    SheetStream := Extractor.PobierzStrumien(SheetPath);
    if SheetStream = nil then
    begin
      // Awaryjnie spróbuj domyślnej ścieżki sheet1.xml
      if not Extractor.RozpakujWybrane(['xl/worksheets/sheet1.xml'], Blad) then
        Exit;
      SheetStream := Extractor.PobierzStrumien('xl/worksheets/sheet1.xml');
    end;

    if SheetStream = nil then
    begin
      Blad := 'Nie znaleziono arkusza danych w pliku XLSX.';
      Exit;
    end;

    SharedStrings := nil;
    SharedStream := Extractor.PobierzStrumien('xl/sharedStrings.xml');
    if SharedStream <> nil then
    begin
      SharedDoc := nil;
      try
        ReadXMLFile(SharedDoc, SharedStream);
        if SharedDoc.DocumentElement <> nil then
        begin
          CountSS := 0;
          Node := SharedDoc.DocumentElement.FirstChild;
          while Node <> nil do
          begin
            if (Node.NodeType = ELEMENT_NODE) and (LocalTagName(Node.NodeName) = 'si') then
            begin
              SetLength(SharedStrings, CountSS + 1);
              SharedStrings[CountSS] := CollectSharedItemText(Node);
              Inc(CountSS);
            end;
            Node := Node.NextSibling;
          end;
        end;
      finally
        SharedDoc.Free;
      end;
    end;

    SheetDoc := nil;
    try
      ReadXMLFile(SheetDoc, SheetStream);
      SheetData := FindFirstChildByTag(SheetDoc.DocumentElement, 'sheetData');
      if SheetData = nil then
      begin
        Blad := 'Arkusz XLSX nie zawiera danych (brak sheetData).';
        Exit;
      end;

      RowIdx := 0;
      RowNode := SheetData.FirstChild;
      while RowNode <> nil do
      begin
        if (RowNode.NodeType = ELEMENT_NODE) and (LocalTagName(RowNode.NodeName) = 'row') then
        begin
          SetLength(Tabela, RowIdx + 1);
          MaxCol := -1;
          ColIdx := -1;
          CellNode := RowNode.FirstChild;
          while CellNode <> nil do
          begin
            if (CellNode.NodeType = ELEMENT_NODE) and (LocalTagName(CellNode.NodeName) = 'c') then
            begin
              CellRef := TDOMElement(CellNode).GetAttribute('r');
              if CellRef <> '' then
                ColIdx := ParseColIndexFromRef(CellRef)
              else
                Inc(ColIdx);

              if ColIdx < 0 then
                ColIdx := 0;

              CellType := TDOMElement(CellNode).GetAttribute('t');
              CellVal := '';
              if CellType = 'inlineStr' then
              begin
                IsNode := FindFirstChildByTag(CellNode, 'is');
                if IsNode <> nil then
                  CellVal := CollectSharedItemText(IsNode);
              end
              else if (CellType <> 'b') and (CellType <> 'e') then
              begin
                ValNode := FindFirstChildByTag(CellNode, 'v');
                if ValNode <> nil then
                begin
                  RawVal := Trim(CollectTextFromNode(ValNode));
                  if CellType = 's' then
                  begin
                    if TryStrToInt(RawVal, IdxSS) and (IdxSS >= 0) and (IdxSS <= High(SharedStrings)) then
                      CellVal := SharedStrings[IdxSS];
                  end
                  else
                    CellVal := RawVal;
                end;
              end;

              if ColIdx > MaxCol then
              begin
                SetLength(Tabela[RowIdx], ColIdx + 1);
                for i := MaxCol + 1 to ColIdx do
                  Tabela[RowIdx][i] := '';
                MaxCol := ColIdx;
              end;
              Tabela[RowIdx][ColIdx] := Trim(CellVal);
            end;
            CellNode := CellNode.NextSibling;
          end;

          if MaxCol >= 0 then
            Inc(RowIdx)
          else
            SetLength(Tabela, RowIdx);
        end;
        RowNode := RowNode.NextSibling;
      end;

      Result := True;
    except
      on E: Exception do
        Blad := 'Błąd parsowania arkusza XLSX: ' + E.Message;
    end;
    SheetDoc.Free;
  finally
    Extractor.Free;
  end;
end;

function WczytajXLS(const SciezkaPliku: string; out Tabela: TStringMatrix;
  out Blad: string): Boolean;
{$IFDEF WINDOWS}
var
  ExcelApp, Workbook, Sheet, UsedRange, DataVar: OleVariant;
  RowsCount, ColsCount, r, c: Integer;
  Val: Variant;
  ComInitialized: Boolean;
begin
  Result := False;
  Tabela := nil;
  Blad := '';

  ComInitialized := Succeeded(CoInitialize(nil));
  ExcelApp := Unassigned;
  Workbook := Unassigned;
  try
    try
      ExcelApp := CreateOleObject('Excel.Application');
      ExcelApp.Visible := False;
      ExcelApp.DisplayAlerts := False;
      Workbook := ExcelApp.Workbooks.Open(WideString(SciezkaPliku), False, True);
      Sheet := Workbook.Worksheets[1];
      UsedRange := Sheet.UsedRange;
      DataVar := UsedRange.Value;

      if VarIsArray(DataVar) then
      begin
        RowsCount := VarArrayHighBound(DataVar, 1) - VarArrayLowBound(DataVar, 1) + 1;
        ColsCount := VarArrayHighBound(DataVar, 2) - VarArrayLowBound(DataVar, 2) + 1;
        SetLength(Tabela, RowsCount);
        for r := 0 to RowsCount - 1 do
        begin
          SetLength(Tabela[r], ColsCount);
          for c := 0 to ColsCount - 1 do
          begin
            Val := DataVar[VarArrayLowBound(DataVar, 1) + r, VarArrayLowBound(DataVar, 2) + c];
            if VarIsNull(Val) or VarIsEmpty(Val) then
              Tabela[r][c] := ''
            else
              Tabela[r][c] := Trim(VarToStr(Val));
          end;
        end;
      end
      else if (not VarIsNull(DataVar)) and (not VarIsEmpty(DataVar)) then
      begin
        SetLength(Tabela, 1);
        SetLength(Tabela[0], 1);
        Tabela[0][0] := Trim(VarToStr(DataVar));
      end;

      Result := True;
    except
      on E: Exception do
        Blad := 'Nie udało się odczytać pliku .xls przez Microsoft Excel (' + E.Message + ').' +
          LineEnding + 'Zapisz plik jako .xlsx lub .csv i spróbuj ponownie.';
    end;
  finally
    try
      if not VarIsEmpty(Workbook) then
        Workbook.Close(False);
    except
    end;
    try
      if not VarIsEmpty(ExcelApp) then
        ExcelApp.Quit;
    except
    end;
    Workbook := Unassigned;
    ExcelApp := Unassigned;
    if ComInitialized then
      CoUninitialize;
  end;
end;
{$ELSE}
begin
  Result := False;
  Tabela := nil;
  Blad := 'Format .xls jest obsługiwany tylko w systemie Windows z programem Excel. Użyj pliku .xlsx lub .csv.';
end;
{$ENDIF}

function CzyWierszPodsumowania(const Wiersz: TStringArray): Boolean;
var
  i: Integer;
  S: string;
begin
  Result := False;
  for i := 0 to High(Wiersz) do
  begin
    S := AnsiLowerCase(Trim(Wiersz[i]));
    if S = '' then
      Continue;
    if (Pos('suma', S) > 0) or (Pos('razem', S) > 0) or
       (Pos('średnia', S) > 0) or (Pos('srednia', S) > 0) or
       (Pos('łącznie', S) > 0) or (Pos('lacznie', S) > 0) or
       (Pos('ogółem', S) > 0) or (Pos('ogolem', S) > 0) or
       (Pos('podsumowanie', S) > 0) then
      Exit(True);
    Exit(False);
  end;
end;

function CzyNaglowekOkres(const S: string): Boolean;
var
  L: string;
begin
  L := AnsiLowerCase(Trim(S));
  Result := (L <> '') and ((Pos('okres', L) > 0) or (Pos('rok', L) > 0) or
    (Pos('lata', L) > 0) or (Pos('data', L) > 0));
end;

function CzyNaglowekPensja(const S: string): Boolean;
var
  L: string;
begin
  L := AnsiLowerCase(Trim(S));
  Result := (L <> '') and ((Pos('pensj', L) > 0) or (Pos('wynagrodz', L) > 0) or
    (Pos('zarob', L) > 0) or (Pos('brutto', L) > 0) or (Pos('kwota', L) > 0) or
    (Pos('dochod', L) > 0) or (Pos('dochód', L) > 0) or (Pos('podstawa', L) > 0) or
    (Pos('mies', L) > 0));
end;

function CzyWierszWygladaJakNaglowek(const Wiersz: TStringArray): Boolean;
var
  i: Integer;
  Dummy: Currency;
begin
  Result := False;
  for i := 0 to High(Wiersz) do
  begin
    if Trim(Wiersz[i]) = '' then
      Continue;
    if CzyNaglowekOkres(Wiersz[i]) or CzyNaglowekPensja(Wiersz[i]) then
      Exit(True);
    if TryParseKwotaImport(Wiersz[i], Dummy) then
      Exit(False);
  end;
end;

function CzyWygladaJakRokLubLp(const S: string): Boolean;
var
  N: Integer;
  T: string;
  Dummy: Currency;
begin
  T := Trim(S);
  if T = '' then
    Exit(False);
  if TryStrToInt(T, N) then
    Result := ((N >= 1) and (N <= 30)) or ((N >= 1970) and (N <= 2100))
  else
    Result := not TryParseKwotaImport(T, Dummy);
end;

function MaKolejnaKwoteWiersza(const Wiersz: TStringArray; OdKolumny: Integer): Boolean;
var
  k: Integer;
  Kw: Currency;
begin
  Result := False;
  for k := OdKolumny + 1 to High(Wiersz) do
    if TryParseKwotaImport(Wiersz[k], Kw) and (Kw > 0) then
      Exit(True);
end;

function FormatujEtykieteOkresu(const S: string; NumerPorzadkowy: Integer): string;
var
  N: Integer;
begin
  Result := Trim(S);
  if Result = '' then
    Result := Format('Rok %d', [NumerPorzadkowy])
  else if TryStrToInt(Result, N) and (N >= 1) and (N <= 30) then
    Result := Format('Rok %d', [N]);
end;

function WyodrebnijPensje10Lat(const Tabela: TStringMatrix;
  out Wiersze: TImportWiersz10LatArray; out Blad: string): Boolean;
var
  Czysta: TStringMatrix;
  i, j, StartRow, KolOkres, KolPensja, Count: Integer;
  NonEmptyCount, FirstNonEmptyIdx: Integer;
  Kwota, CandKwota: Currency;
  OkresLabel, CandLabel: string;
  ZnalezionoKwote: Boolean;
  PoziomyWiersz: Integer;
  PoziomeWiersze: TImportWiersz10LatArray;
begin
  Result := False;
  Wiersze := nil;
  Blad := '';

  // Odfiltruj całkowicie puste wiersze
  Czysta := nil;
  Count := 0;
  for i := 0 to High(Tabela) do
  begin
    ZnalezionoKwote := False;
    for j := 0 to High(Tabela[i]) do
      if Trim(Tabela[i][j]) <> '' then
      begin
        ZnalezionoKwote := True;
        Break;
      end;
    if ZnalezionoKwote then
    begin
      SetLength(Czysta, Count + 1);
      Czysta[Count] := Tabela[i];
      Inc(Count);
    end;
  end;

  if Length(Czysta) = 0 then
  begin
    Blad := 'Plik nie zawiera żadnych danych.';
    Exit;
  end;

  StartRow := 0;
  KolOkres := -1;
  KolPensja := -1;

  if CzyWierszWygladaJakNaglowek(Czysta[0]) then
  begin
    for j := 0 to High(Czysta[0]) do
    begin
      if (KolOkres < 0) and CzyNaglowekOkres(Czysta[0][j]) then
        KolOkres := j;
      if (KolPensja < 0) and CzyNaglowekPensja(Czysta[0][j]) then
        KolPensja := j;
    end;
    if (KolOkres >= 0) and (KolOkres = KolPensja) then
    begin
      // Kolumna mogła mieć tylko nazwę w rodzaju "Rok", a pensja jest w kolejnej kolumnie
      KolPensja := -1;
    end;
    StartRow := 1;
  end;

  // 1. Próba pionowa (każdy rok w osobnym wierszu)
  Count := 0;
  for i := StartRow to High(Czysta) do
  begin
    if CzyWierszPodsumowania(Czysta[i]) then
      Continue;

    if (KolPensja >= 0) and (KolPensja <= High(Czysta[i])) then
    begin
      if TryParseKwotaImport(Czysta[i][KolPensja], Kwota) and (Kwota > 0) then
      begin
        if (KolOkres >= 0) and (KolOkres <= High(Czysta[i])) then
          OkresLabel := FormatujEtykieteOkresu(Czysta[i][KolOkres], Count + 1)
        else
          OkresLabel := Format('Rok %d', [Count + 1]);

        SetLength(Wiersze, Count + 1);
        Wiersze[Count].Okres := OkresLabel;
        Wiersze[Count].Pensja := Kwota;
        Inc(Count);
      end;
      Continue;
    end;

    NonEmptyCount := 0;
    FirstNonEmptyIdx := -1;
    for j := 0 to High(Czysta[i]) do
    begin
      if Trim(Czysta[i][j]) <> '' then
      begin
        Inc(NonEmptyCount);
        if FirstNonEmptyIdx < 0 then
          FirstNonEmptyIdx := j;
      end;
    end;

    if NonEmptyCount = 1 then
    begin
      if TryParseKwotaImport(Czysta[i][FirstNonEmptyIdx], Kwota) and (Kwota > 0) then
      begin
        SetLength(Wiersze, Count + 1);
        Wiersze[Count].Okres := Format('Rok %d', [Count + 1]);
        Wiersze[Count].Pensja := Kwota;
        Inc(Count);
      end;
    end
    else if NonEmptyCount >= 2 then
    begin
      // Szukaj kolumny z etykietą (rok / okres / lp) oraz kolejnej kolumny z kwotą
      OkresLabel := '';
      ZnalezionoKwote := False;
      Kwota := 0;

      for j := 0 to High(Czysta[i]) do
      begin
        CandLabel := Trim(Czysta[i][j]);
        if CandLabel = '' then
          Continue;

        if not ZnalezionoKwote then
        begin
          // Jeśli wygląda na indeks/rok/etykietę i dalej w wierszu jest dodatnia kwota, zachowaj jako etykietę okresu
          if CzyWygladaJakRokLubLp(CandLabel) and MaKolejnaKwoteWiersza(Czysta[i], j) then
          begin
            if (OkresLabel = '') or (Pos('Rok ', FormatujEtykieteOkresu(CandLabel, Count + 1)) <> 1) then
              OkresLabel := CandLabel;
            Continue;
          end;

          if TryParseKwotaImport(CandLabel, CandKwota) and (CandKwota > 0) then
          begin
            Kwota := CandKwota;
            ZnalezionoKwote := True;
            Break;
          end;
        end;
      end;

      // Jeśli wszystkie kolumny po etykiecie nie dały kwoty, a druga kolumna jest jednak kwotą:
      if (not ZnalezionoKwote) and (FirstNonEmptyIdx >= 0) then
      begin
        for j := FirstNonEmptyIdx + 1 to High(Czysta[i]) do
        begin
          if TryParseKwotaImport(Czysta[i][j], CandKwota) and (CandKwota > 0) then
          begin
            OkresLabel := Trim(Czysta[i][FirstNonEmptyIdx]);
            Kwota := CandKwota;
            ZnalezionoKwote := True;
            Break;
          end;
        end;
      end;

      if ZnalezionoKwote and (Kwota > 0) then
      begin
        SetLength(Wiersze, Count + 1);
        Wiersze[Count].Okres := FormatujEtykieteOkresu(OkresLabel, Count + 1);
        Wiersze[Count].Pensja := Kwota;
        Inc(Count);
      end;
    end;
  end;

  // 2. Próba pozioma (gdy użytkownik wpisał lata w kolumnach jednego wiersza)
  if Length(Wiersze) < 10 then
  begin
    PoziomyWiersz := -1;
    Count := 0;
    for i := 0 to High(Czysta) do
    begin
      NonEmptyCount := 0;
      for j := 0 to High(Czysta[i]) do
        if TryParseKwotaImport(Czysta[i][j], CandKwota) and (CandKwota > 0) then
          Inc(NonEmptyCount);
      if NonEmptyCount >= Count then
      begin
        Count := NonEmptyCount;
        PoziomyWiersz := i;
      end;
    end;

    if (PoziomyWiersz >= 0) and (Count > Length(Wiersze)) and
       ((Length(Wiersze) < 2) or (Count >= 5)) then
    begin
      PoziomeWiersze := nil;
      Count := 0;
      for j := 0 to High(Czysta[PoziomyWiersz]) do
      begin
        if TryParseKwotaImport(Czysta[PoziomyWiersz][j], Kwota) and (Kwota > 0) then
        begin
          OkresLabel := '';
          if (PoziomyWiersz > 0) and (j <= High(Czysta[PoziomyWiersz - 1])) then
            OkresLabel := Trim(Czysta[PoziomyWiersz - 1][j]);
          SetLength(PoziomeWiersze, Count + 1);
          PoziomeWiersze[Count].Okres := FormatujEtykieteOkresu(OkresLabel, Count + 1);
          PoziomeWiersze[Count].Pensja := Kwota;
          Inc(Count);
        end;
      end;
      Wiersze := PoziomeWiersze;
    end;
  end;

  if Length(Wiersze) = 0 then
  begin
    Blad := 'Nie znaleziono poprawnych kwot pensji w wybranym pliku.' + LineEnding +
      'Obsługiwane są kolumny z kwotami brutto (np. "Okres;Pensja" lub sama kolumna z kwotami).';
    Exit;
  end;

  Result := True;
end;

function WczytajPensje10LatZPliku(const SciezkaPliku: string;
  out Wiersze: TImportWiersz10LatArray; out Blad: string): Boolean;
var
  Ext: string;
  Tabela: TStringMatrix;
  Ok: Boolean;
begin
  Result := False;
  Wiersze := nil;
  Blad := '';

  if not FileExists(SciezkaPliku) then
  begin
    Blad := 'Wybrany plik nie istnieje: ' + SciezkaPliku;
    Exit;
  end;

  Ext := LowerCase(ExtractFileExt(SciezkaPliku));
  Tabela := nil;

  if (Ext = '.csv') or (Ext = '.txt') then
    Ok := WczytajCSV(SciezkaPliku, Tabela, Blad)
  else if Ext = '.xlsx' then
    Ok := WczytajXLSX(SciezkaPliku, Tabela, Blad)
  else if Ext = '.xls' then
    Ok := WczytajXLS(SciezkaPliku, Tabela, Blad)
  else
  begin
    Blad := 'Nieobsługiwany format pliku (' + Ext + '). Wybierz plik .xlsx, .xls lub .csv.';
    Exit;
  end;

  if not Ok then
    Exit;

  Result := WyodrebnijPensje10Lat(Tabela, Wiersze, Blad);
end;

function ZapiszSzablon10LatCSV(const SciezkaPliku: string; out Blad: string): Boolean;
var
  FS: TFileStream;
  Tresc: UTF8String;
  BOM: array[0..2] of Byte;
  i: Integer;
begin
  Result := False;
  Blad := '';
  Tresc := 'Okres;Sr. pensja mies. brutto (PLN)' + #13#10;
  for i := 1 to 10 do
    Tresc := Tresc + Format('Rok %d;0,00', [i]) + #13#10;

  try
    FS := TFileStream.Create(SciezkaPliku, fmCreate);
    try
      BOM[0] := $EF;
      BOM[1] := $BB;
      BOM[2] := $BF;
      FS.WriteBuffer(BOM[0], 3);
      if Length(Tresc) > 0 then
        FS.WriteBuffer(Tresc[1], Length(Tresc));
      Result := True;
    finally
      FS.Free;
    end;
  except
    on E: Exception do
      Blad := 'Nie udało się zapisać wzoru CSV: ' + E.Message;
  end;
end;

end.
