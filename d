
<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Xử lý chú thích // trong file ZIP</title>
  <!-- Thư viện JSZip xử lý nén / giải nén trực tiếp trên trình duyệt -->
  <script src="https://cdnjs.cloudflare.com/ajax/libs/jszip/3.10.1/jszip.min.js"></script>
  <style>
    body {
      font-family: system-ui, -apple-system, sans-serif;
      max-width: 650px;
      margin: 40px auto;
      padding: 20px;
      background: #f5f7fa;
      color: #333;
    }
    .card {
      background: #fff;
      padding: 24px;
      border-radius: 10px;
      box-shadow: 0 2px 10px rgba(0,0,0,0.08);
    }
    h2 { margin-top: 0; }
    input[type="file"] {
      display: block;
      margin: 16px 0;
      width: 100%;
    }
    button {
      background: #2563eb;
      color: white;
      border: none;
      padding: 10px 20px;
      font-size: 15px;
      border-radius: 6px;
      cursor: pointer;
    }
    button:disabled {
      background: #94a3b8;
      cursor: not-allowed;
    }
    #log {
      margin-top: 20px;
      background: #1e293b;
      color: #e2e8f0;
      padding: 12px;
      border-radius: 6px;
      font-family: monospace;
      font-size: 13px;
      max-height: 280px;
      overflow-y: auto;
      white-space: pre-wrap;
      display: none;
    }
  </style>
</head>
<body>

<div class="card">
  <h2>Xoá bớt chú thích <code>//</code> trong ZIP</h2>
  <p>Giữ lại <b>4 chú thích <code>// ...</code> đầu tiên</b> trong mỗi file văn bản, xoá toàn bộ các chú thích <code>// ...</code> còn lại.</p>
  
  <input type="file" id="zipInput" accept=".zip" />
  <button id="processBtn">Xử lý & Tải ZIP mới</button>

  <div id="log"></div>
</div>

<script>
  const zipInput = document.getElementById('zipInput');
  const processBtn = document.getElementById('processBtn');
  const logBox = document.getElementById('log');

  function addLog(msg) {
    logBox.style.display = 'block';
    logBox.textContent += msg + '\n';
    logBox.scrollTop = logBox.scrollHeight;
  }

  // Kiểm tra file văn bản hay file nhị phân (ảnh, exe, font...) bằng cách tìm byte 0x00
  function isBinaryFile(uint8Array) {
    const checkLength = Math.min(uint8Array.length, 8000);
    for (let i = 0; i < checkLength; i++) {
      if (uint8Array[i] === 0) return true;
    }
    return false;
  }

  // Giữ 4 chú thích // đầu tiên, xoá các chú thích // còn lại
  function filterComments(text) {
    let commentCount = 0;
    let deletedCount = 0;

    // Regex bỏ qua chuỗi ("...", '...', `...`) và chú thích khối (/*...*/), chỉ bắt chú thích //
    const regex = /((["'`])(?:\\[\s\S]|(?!\2)[^\\])*\2|\/\*[\s\S]*?\*\/)|(([ \t]*)\/\/[^\r\n]*(\r?\n)?)/g;

    const result = text.replace(regex, (match, ignoredBlock, quote, commentPart, leadingSpaces, newline, offset, fullStr) => {
      // Nếu là chuỗi hoặc /* ... */ thì giữ nguyên
      if (ignoredBlock) return match;

      // Tránh nhận nhầm đường dẫn URL dạng http:// hoặc https:// ngoài chuỗi
      const slashIndex = offset + leadingSpaces.length;
      if (slashIndex > 0 && fullStr[slashIndex - 1] === ':') {
        return match;
      }

      commentCount++;
      if (commentCount <= 4) {
        return match; // Giữ lại 4 chú thích đầu tiên
      }

      // Từ chú thích thứ 5 trở đi: xoá bỏ
      deletedCount++;
      const isFullLine = (offset === 0 || fullStr[offset - 1] === '\n');
      // Nếu cả dòng chỉ chứa chú thích thì xoá luôn dòng trống đó, nếu chú thích nằm cuối dòng code thì giữ lại ký tự xuống dòng
      return isFullLine ? '' : (newline || '');
    });

    return { result, commentCount, deletedCount };
  }

  processBtn.addEventListener('click', async () => {
    const file = zipInput.files[0];
    if (!file) {
      alert('Vui lòng chọn một file .zip trước!');
      return;
    }

    processBtn.disabled = true;
    logBox.textContent = '';
    addLog(`Đang đọc và giải nén: ${file.name}...`);

    try {
      const zip = await JSZip.loadAsync(file);
      const filenames = Object.keys(zip.files);
      let processedFiles = 0;

      for (const filename of filenames) {
        const zipEntry = zip.files[filename];
        if (zipEntry.dir) continue; // Bỏ qua thư mục

        const rawData = await zipEntry.async('uint8array');
        if (isBinaryFile(rawData)) {
          addLog(`[Bỏ qua file nhị phân] ${filename}`);
          continue;
        }

        // Giải mã UTF-8 và xử lý chú thích
        const text = new TextDecoder('utf-8').decode(rawData);
        const { result, deletedCount } = filterComments(text);

        // Ghi đè nội dung mới vào lại đối tượng zip
        zip.file(filename, result);
        processedFiles++;
        addLog(`[Đã sửa] ${filename} (Xoá ${deletedCount} chú thích)`);
      }

      addLog(`\nĐang nén lại ${processedFiles} file văn bản...`);
      const newZipBlob = await zip.generateAsync({ type: 'blob' });

      // Tạo link tải về tự động
      const downloadUrl = URL.createObjectURL(newZipBlob);
      const a = document.createElement('a');
      a.href = downloadUrl;
      a.download = 'da_sua_' + file.name;
      document.body.appendChild(a);
      a.click();
      a.remove();
      URL.revokeObjectURL(downloadUrl);

      addLog('Hoàn tất! Đã tải file ZIP mới về máy.');
    } catch (err) {
      addLog('Lỗi: ' + err.message);
    } finally {
      processBtn.disabled = false;
    }
  });
</script>

</body>
</html>
