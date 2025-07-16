// netlify/edge-functions/ipa-protector.js (Phiên bản kết hợp User-Agent và Referer)

export default async (request, context) => {
  const userAgent = request.headers.get('user-agent') || '';
  const referer = request.headers.get('referer') || '';
  const ip = context.ip;
  const path = new URL(request.url).pathname;

  // --- LỚP 1: LỌC USER-AGENT (Vẫn là lớp quan trọng nhất) ---
  const isAppleDevice = 
    userAgent.includes('itunesstored') || 
    userAgent.includes('appstored') ||
    userAgent.includes('iPhone') ||
    userAgent.includes('iPad');

  if (!isAppleDevice) {
    console.log(`[IPA_BLOCKED] Reason=NonApple_UserAgent, IP=${ip}, UserAgent=${userAgent}`);
    return new Response('Access Denied. Invalid client.', { status: 403 });
  }

  // --- LỚP 2: KIỂM TRA REFERER (Lớp phòng thủ bổ sung) ---
  // Chỉ áp dụng kiểm tra Referer nếu nó được gửi đến
  // Nếu không có Referer, chúng ta tạm thời cho qua để tránh chặn nhầm người dùng thật
  // nhưng sẽ ghi log lại để theo dõi.
  if (referer) { 
    // Nếu có Referer, nó PHẢI đến từ site plist của bạn
    if (!referer.startsWith('https://plistt.netlify.app/')) {
      console.log(`[IPA_BLOCKED] Reason=InvalidReferer, IP=${ip}, Referer=${referer}`);
      return new Response('Access Denied. Invalid referer.', { status: 403 });
    }
  } else {
    // Ghi log các trường hợp không có Referer để theo dõi
    console.log(`[IPA_WARNING] Reason=MissingReferer, IP=${ip}, UserAgent=${userAgent}`);
  }

  // --- NẾU VƯỢT QUA CẢ 2 LỚP ---
  console.log(`[IPA_ALLOWED] IP=${ip}, Path=${path}, Referer=${referer}`);
  return context.next();
};
