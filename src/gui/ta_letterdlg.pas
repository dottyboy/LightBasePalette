unit ta_letterdlg;
{ Uredjivac dopisa: postavke lijevo, desno stranica kakva ce se ispisati (polja su plocice); pregled, Word i PDF. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Dialogs, StdCtrls, ExtCtrls, Graphics,
  ta_meta, ta_letter, ta_reportengine, ta_reportview, ta_propedit;

{ True ako je dopis spremljen. ANew = True: naziv se jos moze mijenjati. }
function EditLetter(AOwner: TComponent; ADb: TAppDb; const AName: string; ANew: Boolean): Boolean;
{ Pregled svih dopisa (ili jednog: AKey = vrijednost prvog polja primatelja). }
procedure PreviewLetter(AOwner: TComponent; ADb: TAppDb; const AName: string; const AKey: string = '');
{ "Naziv > datoteka.docx|.pdf" (makro exportletter; AKey se moze dodati kao Naziv@kljuc) }
function ExportLetterNamed(ADb: TAppDb; const AArg: string; out AErr: string): Boolean;
{ ucitaj spremljeni dopis; nil ako ga nema }
function LoadLetter(ADb: TAppDb; const AName: string): TaLetterDef;

implementation

uses
  ta_i18n, ta_richtext, ta_ownrich;


function LoadLetter(ADb: TAppDb; const AName: string): TaLetterDef;
var
  Js: string;
begin
  Result := nil;
  Js := ADb.LoadObject('_sys_letters', AName);
  if Js = '' then Exit;
  Result := TaLetterDef.Create;
  Result.FromJson(Js);
  Result.Name := AName;
end;

procedure PreviewLetter(AOwner: TComponent; ADb: TAppDb; const AName: string; const AKey: string);
var
  D: TaLetterDef;
  Rep: TaRenderedReport;
  Err: string;
  Pv: TaReportPreview;
begin
  D := LoadLetter(ADb, AName);
  if D = nil then begin ShowMessage(Tr('There is no letter: ') + AName); Exit; end;
  try
    ADb.ClearParams;
    Rep := RenderLetters(ADb, D, Err, AKey);
    if Rep = nil then begin ShowMessage(Tr('The letter cannot be composed: ') + Err); Exit; end;
    if Rep.PageCount = 0 then
    begin
      Rep.Free;
      ShowMessage(Tr('There is no letter to print (no recipient satisfies the filter).'));
      Exit;
    end;
    Pv := TaReportPreview.CreatePreview(AOwner, Rep, 'Dopis: ' + AName);
    try
      Pv.ShowModal;
    finally
      Pv.Free;
    end;
  finally
    D.Free;
  end;
end;

function ExportLetterNamed(ADb: TAppDb; const AArg: string; out AErr: string): Boolean;
var
  P, K: Integer;
  Nm, Key, Dest, Ext: string;
  D: TaLetterDef;
  Rep: TaRenderedReport;
begin
  Result := False;
  AErr := '';
  P := Pos('>', AArg);
  if P = 0 then begin AErr := 'Oblik je: dopis > datoteka.docx (ili .pdf)'; Exit; end;
  Nm := Trim(Copy(AArg, 1, P - 1));
  Dest := Trim(Copy(AArg, P + 1, MaxInt));
  Key := '';
  K := Pos('@', Nm);
  if K > 0 then begin Key := Trim(Copy(Nm, K + 1, MaxInt)); Nm := Trim(Copy(Nm, 1, K - 1)); end;
  D := LoadLetter(ADb, Nm);
  if D = nil then begin AErr := Tr('There is no letter: ') + Nm; Exit; end;
  try
    ForceDirectories(ExtractFilePath(ExpandFileName(Dest)));
    Ext := LowerCase(ExtractFileExt(Dest));
    ADb.ClearParams;
    if Ext = '.pdf' then
    begin
      Rep := RenderLetters(ADb, D, AErr, Key);
      if Rep = nil then Exit;
      try
        Result := ExportPdf(Rep, Dest, AErr);
      finally
        Rep.Free;
      end;
    end
    else if Ext = '.html' then
    begin
      Rep := RenderLetters(ADb, D, AErr, Key);
      if Rep = nil then Exit;
      try
        Result := ExportHtml(Rep, Dest);
        if not Result then AErr := Tr('The file was not saved.');
      finally
        Rep.Free;
      end;
    end
    else Result := ExportLettersDocx(ADb, D, Dest, AErr, Key);
  finally
    D.Free;
  end;
end;

{ ---------------- uredjivac ---------------- }

type
  TLetterDlg = class
  public
    Db: TAppDb;
    Form: TForm;
    Name, Source, Filter, TotalField, TotalLabel, FontPx: TEdit;
    SrcBox: TComboBox;
    Detail, Cols: TMemo;
    Body: TaOwnRichEdit;
    InsBox: TComboBox;
    Saved: Boolean;
    IsNew: Boolean;
    Header, Footer: string;
    LogoW, SignW: Integer;
    procedure RefreshPictures;
    function HavePicture(const AName: string): Boolean;
    procedure PictureResized(Sender: TObject);
    procedure EditFrame(Sender: TObject; AFooter: Boolean);
    procedure HeaderClick(Sender: TObject);
    procedure FooterClick(Sender: TObject);
    procedure SrcChange(Sender: TObject);
    procedure InsertChange(Sender: TObject);
    procedure FontChange(Sender: TObject);
    procedure TableChange(Sender: TObject);
    procedure ColumnsDragged(Sender: TObject);
    procedure RefreshTable;
    procedure SaveClick(Sender: TObject);
    procedure PreviewClick(Sender: TObject);
    procedure WordClick(Sender: TObject);
    procedure PdfClick(Sender: TObject);
    function ToDef: TaLetterDef;
    function Save: Boolean;
    procedure RefreshFields;
  end;

function TLetterDlg.ToDef: TaLetterDef;
begin
  Result := TaLetterDef.Create;
  Result.Name := Trim(Name.Text);
  Result.Source := Trim(SrcBox.Text);
  Result.Filter := Trim(Filter.Text);
  Result.DetailSql := Trim(Detail.Text);
  Result.Columns := Trim(Cols.Text);
  Result.Body := Body.Html;
  Result.Header := Header;
  Result.Footer := Footer;
  Result.LogoW := LogoW;
  Result.SignW := SignW;
  Result.TotalField := Trim(TotalField.Text);
  Result.TotalLabel := Trim(TotalLabel.Text);
  if Result.TotalLabel = '' then Result.TotalLabel := 'Ukupno';
  Result.FontPx := StrToIntDef(Trim(FontPx.Text), 15);
  if (Result.FontPx < 8) or (Result.FontPx > 40) then Result.FontPx := 15;
end;

function TLetterDlg.Save: Boolean;
var
  D: TaLetterDef;
begin
  Result := False;
  D := ToDef;
  try
    if D.Name = '' then begin ShowMessage(Tr('Enter a letter name.')); Exit; end;
    if IsNew and (Db.LoadObject('_sys_letters', D.Name) <> '') then
      if MessageDlg(Tr('A letter with that name already exists. Overwrite it?'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    Db.SaveObject('_sys_letters', D.Name, D.ToJson);
    IsNew := False;
    Name.ReadOnly := True;
    Form.Caption := Tr('Letter: ') + D.Name + Tr(' (saved)');
    Saved := True;
    Result := True;
  finally
    D.Free;
  end;
end;

procedure TLetterDlg.SaveClick(Sender: TObject);
begin
  Save;
end;

{ pregled radi nad onim sto je trenutno upisano (privremeno spremanje pod istim nazivom) }
procedure TLetterDlg.PreviewClick(Sender: TObject);
begin
  if not Save then Exit;
  PreviewLetter(Form, Db, Trim(Name.Text));
end;

procedure TLetterDlg.WordClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Err: string;
begin
  if not Save then Exit;
  Dlg := TSaveDialog.Create(nil);
  try
    Dlg.Filter := 'Word dokument (*.docx)|*.docx';
    Dlg.DefaultExt := 'docx';
    Dlg.FileName := Trim(Name.Text) + '.docx';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt];
    if not Dlg.Execute then Exit;
    if ExportLetterNamed(Db, Trim(Name.Text) + ' > ' + Dlg.FileName, Err) then ShowMessage(Tr('Saved: ') + Dlg.FileName)
    else ShowMessage(Tr('Export failed: ') + Err);
  finally
    Dlg.Free;
  end;
end;

procedure TLetterDlg.PdfClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Err: string;
begin
  if not Save then Exit;
  Dlg := TSaveDialog.Create(nil);
  try
    Dlg.Filter := 'PDF (*.pdf)|*.pdf';
    Dlg.DefaultExt := 'pdf';
    Dlg.FileName := Trim(Name.Text) + '.pdf';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt];
    if not Dlg.Execute then Exit;
    if ExportLetterNamed(Db, Trim(Name.Text) + ' > ' + Dlg.FileName, Err) then ShowMessage(Tr('Saved: ') + Dlg.FileName)
    else ShowMessage(Tr('Export failed: ') + Err);
  finally
    Dlg.Free;
  end;
end;

{ polja izvora i posebne oznake za umetanje u tekst }
procedure TLetterDlg.RefreshFields;
var
  F: TStringList;
  I: Integer;
begin
  InsBox.Items.Clear;
  InsBox.Items.Add('(umetni polje ili oznaku…)');
  F := FieldNamesOf(Db, Trim(SrcBox.Text));
  try
    for I := 0 to F.Count - 1 do InsBox.Items.Add('[' + F[I] + ']');
  finally
    F.Free;
  end;
  InsBox.Items.Add('[tablica]');
  InsBox.Items.Add('[logo]');
  InsBox.Items.Add('[potpis]');
  InsBox.Items.Add('[ukupno]');
  InsBox.Items.Add('[stavki]');
  InsBox.Items.Add('[datum]');
  InsBox.Items.Add('[vrijeme]');
  InsBox.Items.Add('[korisnik]');
  InsBox.Items.Add('[firma_naziv]');
  InsBox.Items.Add('[firma_adresa]');
  InsBox.Items.Add('[firma_mjesto]');
  InsBox.Items.Add('[firma_iban]');
  InsBox.Items.Add('{izraz}');
  InsBox.ItemIndex := 0;
end;

procedure TLetterDlg.SrcChange(Sender: TObject);
begin
  RefreshFields;
  RefreshTable;
end;

{ tablica u listu prema onome sto je upisano lijevo, s redcima prvog primatelja }
procedure TLetterDlg.RefreshTable;
var
  D: TaLetterDef;
  T: TRtTable;
  Err: string;
begin
  if Body = nil then Exit;
  D := ToDef;
  try
    Db.ClearParams;
    if not LetterTablePreview(Db, D, 5, T, Err) then T := Default(TRtTable);
    Body.Surface.SetTable(T);
    if Err <> '' then
    begin
      Body.Surface.Hint := Err;
      Body.Surface.ShowHint := True;
    end
    else Body.Surface.ShowHint := False;
  finally
    D.Free;
  end;
end;

procedure TLetterDlg.TableChange(Sender: TObject);
begin
  RefreshTable;
end;

{ povucene sirine upisuju se u popis stupaca (peti dio retka); bez popisa on nastaje iz upita }
procedure TLetterDlg.ColumnsDragged(Sender: TObject);
var
  Titles: array of string;
  Weights: array of Double;
  D: TaLetterDef;
  T: TRtTable;
  Err: string;
  I, N: Integer;
begin
  N := Body.Surface.ColumnCount;
  SetLength(Weights, N);
  for I := 0 to N - 1 do Weights[I] := Body.Surface.ColumnWeight(I);
  D := ToDef;
  try
    SetLength(Titles, 0);
    if Trim(D.Columns) = '' then
    begin
      if not LetterTablePreview(Db, D, 0, T, Err) then Exit;
      Titles := T.Titles;
    end;
    Cols.Text := LetterColumnsWithWeights(D.Columns, Titles, Weights);
  finally
    D.Free;
  end;
end;

procedure TLetterDlg.InsertChange(Sender: TObject);
var
  T, E: string;
begin
  if InsBox.ItemIndex <= 0 then Exit;
  T := InsBox.Items[InsBox.ItemIndex];
  InsBox.ItemIndex := 0;
  if T = '{izraz}' then
  begin
    E := '';
    if not InputQuery(Tr('Expression'), Tr('Expression, e.g. Zaokruzi([dug] * 1.1, 2)'), E) or (Trim(E) = '') then Exit;
    T := '{' + Trim(E) + '}';
  end;
  if (T = '[logo]') and not HavePicture('logo') then Exit;
  if (T = '[potpis]') and not HavePicture('potpis') then Exit;
  Body.Surface.InsertField(T, (T = '[tablica]') or (T = '[logo]') or (T = '[potpis]'));
  if Body.Surface.CanFocus then Body.Surface.SetFocus;
end;

procedure TLetterDlg.RefreshPictures;
begin
  Body.Surface.SetPicture('logo', LetterPictureBytes(Db, 'logo'), LogoW);
  Body.Surface.SetPicture('potpis', LetterPictureBytes(Db, 'potpis'), SignW);
end;

{ slika jos nije zadana: odabere se datoteka i sprema uz podatke o tvrtki }
function TLetterDlg.HavePicture(const AName: string): Boolean;
var
  Dlg: TOpenDialog;
  Err: string;
begin
  if LetterPictureBytes(Db, AName) <> '' then Exit(True);
  Result := False;
  Dlg := TOpenDialog.Create(nil);
  try
    Dlg.Filter := 'PNG, JPEG|*.png;*.jpg;*.jpeg;*.PNG;*.JPG;*.JPEG';
    if not Dlg.Execute then Exit;
    if not LetterSetPicture(Db, AName, Dlg.FileName, Err) then
    begin
      ShowMessage(Err);
      Exit;
    end;
    RefreshPictures;
    Result := True;
  finally
    Dlg.Free;
  end;
end;

procedure TLetterDlg.PictureResized(Sender: TObject);
begin
  LogoW := Body.Surface.PictureWidth('logo');
  SignW := Body.Surface.PictureWidth('potpis');
end;

type
  { prozor za zaglavlje ili podnozje: sirine kao tekst na listu }
  TFrameDlg = class
  public
    Owner_: TLetterDlg;
    Ed: TaOwnRichEdit;
    Box: TComboBox;
    procedure Insert(Sender: TObject);
  end;

procedure TFrameDlg.Insert(Sender: TObject);
var
  T, E: string;
begin
  if Box.ItemIndex <= 0 then Exit;
  T := Box.Items[Box.ItemIndex];
  Box.ItemIndex := 0;
  if T = '{izraz}' then
  begin
    E := '';
    if not InputQuery(Tr('Expression'), Tr('Expression, e.g. Zaokruzi([dug] * 1.1, 2)'), E) or (Trim(E) = '') then Exit;
    T := '{' + Trim(E) + '}';
  end;
  if (T = '[logo]') and not Owner_.HavePicture('logo') then Exit;
  if (T = '[potpis]') and not Owner_.HavePicture('potpis') then Exit;
  Ed.Surface.InsertField(T, (T = '[logo]') or (T = '[potpis]'));
  if Ed.Surface.CanFocus then Ed.Surface.SetFocus;
end;

procedure TLetterDlg.EditFrame(Sender: TObject; AFooter: Boolean);
var
  F: TForm;
  D: TFrameDlg;
  Html: string;
  I: Integer;
begin
  F := TForm.CreateNew(Form);
  D := TFrameDlg.Create;
  try
    D.Owner_ := Self;
    if AFooter then F.Caption := Tr('Footer (repeats on every page)') else F.Caption := Tr('Header (repeats on every page)');
    F.SetBounds(0, 0, DefPageW - 2 * LetterMargin + 28, 320);
    F.Position := poOwnerFormCenter;
    D.Box := TComboBox.Create(F);
    D.Box.Parent := F;
    D.Box.Style := csDropDownList;
    D.Box.SetBounds(8, 6, 280, 26);
    D.Box.Items.Assign(InsBox.Items);
    I := D.Box.Items.IndexOf('[tablica]');
    if I >= 0 then D.Box.Items.Delete(I);
    D.Box.Items.Insert(1, '[stranica]');
    D.Box.Items.Insert(2, '[stranica_ukupno]');
    D.Box.ItemIndex := 0;
    D.Box.OnChange := @D.Insert;
    D.Ed := TaOwnRichEdit.Create(F);
    D.Ed.Parent := F;
    D.Ed.SetBounds(0, 38, F.ClientWidth, F.ClientHeight - 80);
    D.Ed.Anchors := [akLeft, akTop, akRight, akBottom];
    D.Ed.Surface.FieldChips := True;
    D.Ed.Surface.SetBaseFont(RtFontName, StrToIntDef(Trim(FontPx.Text), 15));
    if AFooter then D.Ed.Html := Footer else D.Ed.Html := Header;
    with TButton.Create(F) do
    begin
      Parent := F; Caption := Tr('OK'); ModalResult := mrOk;
      SetBounds(F.ClientWidth - 220, F.ClientHeight - 36, 100, 30);
      Anchors := [akRight, akBottom];
    end;
    with TButton.Create(F) do
    begin
      Parent := F; Caption := Tr('Cancel'); ModalResult := mrCancel; Cancel := True;
      SetBounds(F.ClientWidth - 112, F.ClientHeight - 36, 100, 30);
      Anchors := [akRight, akBottom];
    end;
    if F.ShowModal <> mrOk then Exit;
    Html := D.Ed.Html;
    if Trim(RtToPlain(Html)) = '' then Html := '';
    if AFooter then Footer := Html else Header := Html;
    Body.Surface.SetFrame(Header, Footer);
  finally
    D.Free;
    F.Free;
  end;
end;

procedure TLetterDlg.HeaderClick(Sender: TObject);
begin
  EditFrame(Sender, False);
end;

procedure TLetterDlg.FooterClick(Sender: TObject);
begin
  EditFrame(Sender, True);
end;

procedure TLetterDlg.FontChange(Sender: TObject);
var
  Px: Integer;
begin
  Px := StrToIntDef(Trim(FontPx.Text), 0);
  if (Px >= 8) and (Px <= 40) then Body.Surface.SetBaseFont(RtFontName, Px);
end;

function EditLetter(AOwner: TComponent; ADb: TAppDb; const AName: string; ANew: Boolean): Boolean;
var
  D: TLetterDlg;
  Def: TaLetterDef;
  T: TStringList;
  Side, Main, Row: TPanel;

  function L_(const ACap: string; X, Y: Integer): TLabel;
  begin
    Result := TLabel.Create(D.Form);
    Result.Parent := Side;
    Result.Caption := ACap;
    Result.SetBounds(X, Y, 340, 18);
  end;

  function Ed(X, Y, W: Integer): TEdit;
  begin
    Result := TEdit.Create(D.Form);
    Result.Parent := Side;
    Result.SetBounds(X, Y, W, 26);
  end;

  function Mm(X, Y, W, H: Integer): TMemo;
  begin
    Result := TMemo.Create(D.Form);
    Result.Parent := Side;
    Result.SetBounds(X, Y, W, H);
    Result.ScrollBars := ssAutoBoth;
    Result.WordWrap := False;
    Result.Font.Name := 'DejaVu Sans Mono';
    Result.Font.Size := 9;
  end;

  function Bt(const ACap: string; X, Y: Integer; AClick: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(D.Form);
    Result.Parent := Side;
    Result.Caption := ACap;
    Result.SetBounds(X, Y, 108, 30);
    Result.OnClick := AClick;
    Result.Anchors := [akLeft, akBottom];
  end;

begin
  D := TLetterDlg.Create;
  D.Db := ADb;
  D.IsNew := ANew;
  D.Form := TForm.CreateNew(AOwner);
  try
    D.Form.Caption := Tr('Letter: ') + AName;
    { stranica A4 (794) s rubom stane uz stupac postavki }
    D.Form.SetBounds(0, 0, 1240, 720);
    if D.Form.Width > Screen.Width - 20 then D.Form.Width := Screen.Width - 20;
    if D.Form.Height > Screen.Height - 60 then D.Form.Height := Screen.Height - 60;
    D.Form.Position := poOwnerFormCenter;
    Side := TPanel.Create(D.Form);
    Side.Parent := D.Form;
    Side.BevelOuter := bvNone;
    Side.SetBounds(0, 0, 364, D.Form.Height);
    Side.Align := alLeft;
    Main := TPanel.Create(D.Form);
    Main.Parent := D.Form;
    Main.BevelOuter := bvNone;
    Main.Align := alClient;
    L_(Tr('Letter name'), 12, 8);
    D.Name := Ed(12, 28, 340);
    L_(Tr('Recipients (one letter per row)'), 12, 60);
    D.SrcBox := TComboBox.Create(D.Form);
    D.SrcBox.Parent := Side;
    D.SrcBox.SetBounds(12, 80, 340, 26);
    T := ADb.UserTables;
    try D.SrcBox.Items.AddStrings(T); finally T.Free; end;
    T := ADb.ListObjects('_sys_queries');
    try D.SrcBox.Items.AddStrings(T); finally T.Free; end;
    D.SrcBox.OnChange := @D.SrcChange;
    D.SrcBox.OnExit := @D.SrcChange;
    L_(Tr('Filter (SQL condition; empty = all)'), 12, 112);
    D.Filter := Ed(12, 132, 340);
    L_('SQL stavki ({polje} = polje primatelja)', 12, 166);
    D.Detail := Mm(12, 186, 340, 96);
    L_(Tr('Table columns: field|Title|format|alignment|share'), 12, 290);
    D.Cols := Mm(12, 310, 340, 96);
    L_(Tr('Column sum'), 12, 414);
    D.TotalField := Ed(12, 434, 150);
    L_(Tr('Sum name'), 180, 414);
    D.TotalLabel := Ed(180, 434, 150);
    L_(Tr('Font size (px)'), 12, 468);
    D.FontPx := Ed(12, 488, 80);
    Bt(Tr('Preview'), 12, D.Form.Height - 84, @D.PreviewClick);
    Bt('Word…', 128, D.Form.Height - 84, @D.WordClick);
    Bt('PDF…', 244, D.Form.Height - 84, @D.PdfClick);
    Bt(Tr('Save'), 12, D.Form.Height - 46, @D.SaveClick);
    with Bt(Tr('Close'), 128, D.Form.Height - 46, nil) do ModalResult := mrCancel;

    Row := TPanel.Create(D.Form);
    Row.Parent := Main;
    Row.BevelOuter := bvNone;
    Row.Height := 36;
    Row.Align := alTop;
    D.InsBox := TComboBox.Create(D.Form);
    D.InsBox.Parent := Row;
    D.InsBox.Style := csDropDownList;
    D.InsBox.SetBounds(8, 5, 280, 26);
    D.InsBox.OnChange := @D.InsertChange;
    with TButton.Create(D.Form) do
    begin
      Parent := Row; Caption := Tr('Header…'); SetBounds(298, 4, 120, 28); OnClick := @D.HeaderClick;
    end;
    with TButton.Create(D.Form) do
    begin
      Parent := Row; Caption := Tr('Footer…'); SetBounds(424, 4, 120, 28); OnClick := @D.FooterClick;
    end;
    D.Body := TaOwnRichEdit.Create(D.Form);
    D.Body.Parent := Main;
    D.Body.Align := alClient;
    D.Body.Surface.PageMode := True;
    D.Body.Surface.FieldChips := True;
    D.Body.Surface.SetPage(DefPageW, DefPageH, LetterMargin);
    { vrijednosti }
    Def := LoadLetter(ADb, AName);
    if Def = nil then
    begin
      Def := TaLetterDef.Create;
      Def.Name := AName;
      Def.Body := '#>[firma_naziv]' + LineEnding + '>[firma_mjesto], [datum]' + LineEnding + LineEnding + '#[naziv]' + LineEnding + LineEnding +
        Tr('Dear Sir or Madam,') + LineEnding + LineEnding + Tr('Write the text of the letter here.') + LineEnding + LineEnding + Tr('Yours sincerely,') + LineEnding + '[firma_naziv]';
    end;
    try
      D.Name.Text := Def.Name;
      D.Name.ReadOnly := not ANew;
      D.SrcBox.Text := Def.Source;
      D.Filter.Text := Def.Filter;
      D.Detail.Text := Def.DetailSql;
      D.Cols.Text := Def.Columns;
      D.TotalField.Text := Def.TotalField;
      D.TotalLabel.Text := Def.TotalLabel;
      D.FontPx.Text := IntToStr(Def.FontPx);
      D.Body.Surface.SetBaseFont(RtFontName, Def.FontPx);
      D.Header := Def.Header;
      D.Footer := Def.Footer;
      D.LogoW := Def.LogoW;
      D.SignW := Def.SignW;
      D.RefreshPictures;
      D.Body.Surface.SetFrame(D.Header, D.Footer);
      D.Body.Surface.OnFrame := @D.EditFrame;
      D.Body.Surface.OnPicture := @D.PictureResized;
      { stari zapis (> ^ #) otvara se vec oblikovan; sprema se tako tek na Spremi }
      D.Body.Html := LetterBodyToHtml(Def.Body);
    finally
      Def.Free;
    end;
    D.FontPx.OnChange := @D.FontChange;
    D.Detail.OnExit := @D.TableChange;
    D.Cols.OnExit := @D.TableChange;
    D.Filter.OnExit := @D.TableChange;
    D.TotalField.OnExit := @D.TableChange;
    D.TotalLabel.OnExit := @D.TableChange;
    D.Body.Surface.OnColumns := @D.ColumnsDragged;
    D.RefreshFields;
    D.RefreshTable;
    D.Form.ShowModal;
    Result := D.Saved;
  finally
    D.Form.Free;
    D.Free;
  end;
end;

end.
