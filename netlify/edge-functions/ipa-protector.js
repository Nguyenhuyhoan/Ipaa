// netlify/edge-functions/ipa-protector.js

export default async (request, context) => {
  // Lấy thông tin từ request
  const userAgent = request.headers.get('user-agent') || '';
  const ip = context.ip;
  const path = new URL(request.url).pathname;

  // Danh sách các từ khóa nhận diện thiết bị Apple đang cài đặt
  const isAppleDevice = 
    userAgent.includes('itunesstored') || 
    userAgent.includes('appstored') ||
    userAgent.includes('iPhone') ||
    userAgent.includes('iPad');

  // Nếu KHÔNG PHẢI là thiết bị Apple, chặn ngay lập tức
  if (!isAppleDevice) {
    console.log(`[IPA_BLOCKED] IP=${ip}, UserAgent=${userAgent}, Path=${path}`);
    return new Response('Access Denied. Direct downloads are not allowed.', { status: 403 });
  }

  // Nếu là thiết bị Apple, ghi log và cho phép tải
  console.log(`[IPA_ALLOWED] IP=${ip}, UserAgent=${userAgent}, Path=${path}`);
  return context.next();
};
