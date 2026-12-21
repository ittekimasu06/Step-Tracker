param(
    [string]$DocxPath = "E:\steptrack\_thesis\build\test.docx",
    [string]$OutDir = "E:\steptrack\_thesis\build",
    [int]$MaxPages = 0,
    [int[]]$Pages = @()
)
Remove-Item "$OutDir\page-*.png" -ErrorAction SilentlyContinue
$pdfPath = [System.IO.Path]::ChangeExtension($DocxPath, ".pdf")
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$doc = $word.Documents.Open($DocxPath)
$doc.Fields.Update() | Out-Null
$doc.SaveAs2($pdfPath, 17)
$doc.Close([ref]0)
$word.Quit()

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$asTaskAction = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0]
function Await($WinRtTask, $ResultType) {
    $asTask = $asTaskGeneric.MakeGenericMethod($ResultType)
    $netTask = $asTask.Invoke($null, @($WinRtTask))
    $netTask.Wait(-1) | Out-Null
    $netTask.Result
}
function AwaitAction($WinRtTask) {
    $netTask = $asTaskAction.Invoke($null, @($WinRtTask))
    $netTask.Wait(-1) | Out-Null
}
[Windows.Data.Pdf.PdfDocument,Windows.Data.Pdf,ContentType=WindowsRuntime] | Out-Null
[Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime] | Out-Null
$file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($pdfPath)) ([Windows.Storage.StorageFile])
$pdf = Await ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($file)) ([Windows.Data.Pdf.PdfDocument])
Write-Output "Pages: $($pdf.PageCount)"
$indices = @()
if ($Pages.Count -gt 0) { $indices = $Pages } else { $top = if ($MaxPages -gt 0) { [Math]::Min($MaxPages, $pdf.PageCount) } else { $pdf.PageCount }; $indices = 0..($top - 1) }
foreach ($i in $indices) {
    if ($i -ge $pdf.PageCount) { continue }
    $page = $pdf.GetPage($i)
    $outPath = Join-Path $OutDir "page-$i.png"
    $stream = New-Object Windows.Storage.Streams.InMemoryRandomAccessStream
    $opts = New-Object Windows.Data.Pdf.PdfPageRenderOptions
    $opts.DestinationWidth = [uint32]1200
    AwaitAction ($page.RenderToStreamAsync($stream, $opts))
    $netStream = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($stream.GetInputStreamAt(0))
    $fileStream = [System.IO.File]::Create($outPath)
    $netStream.CopyTo($fileStream)
    $fileStream.Dispose()
    $page.Dispose()
}
Write-Output "done"
