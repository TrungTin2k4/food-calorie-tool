// seedIngredients.js
const mongoose = require('mongoose');
const connectDB = require('./db');
const Ingredient = require('./models/Ingredient');

const ingredientsData = [

  /* ===================== THỊT ===================== */
  { name: 'ức gà', price: 85000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/uc_ga.jpg' },
  { name: 'đùi gà', price: 75000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/dui_ga.jpg' },
  { name: 'nạc heo', price: 120000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/nac_heo.jpg' },
  { name: 'thịt heo băm', price: 110000, unit: 'kg', aliases: ['thịt băm'], category: 'thịt', image_url: '/images/ingredients/thit_heo_bam.jpg' },
  { name: 'bò ', price: 250000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/bo_than.jpg' },
  { name: 'sườn', price: 135000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/suon.jpg' },
  { name: 'chả', price: 95000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/cha.jpg' },
  { name: 'nem', price: 85000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/nem.jpg' },
  { name: 'bì', price: 65000, unit: 'kg', category: 'thịt', image_url: '/images/ingredients/bi.jpg' },

  /* ===================== CÁ & HẢI SẢN ===================== */
  { name: 'cá hồi', price: 350000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/ca_hoi.jpg' },
  { name: 'cá lóc', price: 95000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/ca_loc.jpg' },
  { name: 'cá thu', price: 85000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/ca_thu.jpg' },
  { name: 'cá ngừ', price: 150000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/ca_ngu.jpg' },
  { name: 'cá ngừ hộp', price: 180000, unit: 'kg', category: 'hải sản', image_url: "/images/ingredients/ca_ngu_hop.jpg" },
  { name: 'cá trích', price: 65000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/ca_trich.jpg' },
  { name: 'tôm', price: 180000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/tom.jpg' },
  { name: 'mực', price: 120000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/muc.jpg' },
  { name: 'cua', price: 200000, unit: 'kg', category: 'hải sản', image_url: '/images/ingredients/cua.jpg' },

  /* ===================== RAU CỦ ===================== */
  { name: 'bông cải xanh', price: 35000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/bong_cai_xanh.jpg' },
  { name: 'bông cải', price: 30000, unit: 'kg', category: 'rau củ', image_url: "/images/ingredients/bong_cai.jpg" },
  { name: 'cải thìa', price: 15000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/cai_thia.jpg' },
  { name: 'cải bó xôi', price: 20000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/cai_bo_xoi.jpg' },
  { name: 'cải ngọt', price: 12000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/cai_ngot.jpg' },
  { name: 'lá cải', price: 15000, unit: 'kg', category: 'rau củ', image_url: "/images/ingredients/raucai.jpg" },
  { name: 'rau', price: 10000, unit: 'kg', category: 'rau củ', image_url: "/images/ingredients/raulonxon.jpg" },
  { name: 'rau sống', price: 15000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/rau_song.jpg' },
  { name: 'rau dền', price: 12000, unit: 'kg', category: 'rau củ', image_url: "/images/ingredients/rau_den.jpg" },
  { name: 'mướp', price: 12000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/muop.jpg' },
  { name: 'rau muống', price: 8000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/rau_muong.jpg' },
  { name: 'xà lách', price: 25000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/xa_lach.jpg' },
  { name: 'dưa leo', price: 15000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/dua_leo.jpg' },
  { name: 'cà chua', price: 20000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/ca_chua.jpg' },
  { name: 'cà chua bi', price: 35000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/ca_chua_bi.jpg' },
  { name: 'bí ngòi', price: 12000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/bi_ngoi.jpg' },
  { name: 'bí đỏ', price: 15000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/bi_do.jpg' },
  { name: 'bí xanh', price: 10000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/bi_xanh.jpg' },
  { name: 'măng tây', price: 65000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/mang_tay.jpg' },
  { name: 'ớt chuông', price: 40000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/ot_chuong.jpg' },
  { name: 'đậu Hà Lan', price: 35000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/dau_ha_lan.jpg' },
  { name: 'giá đỗ', price: 10000, unit: 'kg', category: 'rau củ', image_url: "/images/ingredients/gia.jpg" },
 { name: 'khoai lang', price: 12000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/khoai_lang.jpg' },
  { name: 'khoai tây', price: 18000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/khoai_tay.jpg' },
  { name: 'su su', price: 8000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/su_su.jpg' },
    { name: 'cà rốt', price: 15000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/ca_rot.jpg' },
  { name: 'bắp cải', price: 12000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/bap_cai.jpg' },
  
  
  { name: 'nấm', price: 30000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/nam.jpg' },
  { name: 'nấm rơm', price: 45000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/nam_rom.jpg' },
  { name: 'nấm đông cô', price: 60000, unit: 'kg', category: 'rau củ', image_url: '/images/ingredients/nam_dong_co.jpg' },

  /* ===================== GIA VỊ ===================== */
  { name: 'tỏi', price: 45000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/toi.jpg' },
  { name: 'hành lá', price: 30000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/hanh_la.jpg' },
  { name: 'gừng', price: 35000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/gung.jpg' },
  { name: 'sả', price: 25000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/sa.jpg' },
  { name: 'ớt', price: 40000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/ot.jpg' },
  { name: 'nghệ', price: 50000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/nghe.jpg' },
  { name: 'chanh', price: 35000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/chanh.jpg' },
  { name: 'lá chanh', price: 15000, unit: '100g', category: 'gia vị', image_url: '/images/ingredients/la_chanh.jpg' },
  { name: 'lá lốt', price: 20000, unit: '100g', category: 'gia vị', image_url: '/images/ingredients/la_lot.jpg' },
  { name: 'rau thơm', price: 10000, unit: 'bó', category: 'gia vị', image_url: '/images/ingredients/rau_thom.jpg' },
  { name: 'muối', price: 8000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/muoi.jpg' },
  { name: 'tiêu', price: 120000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/tieu.jpg' },
  { name: 'tiêu xanh', price: 350000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/tieu_xanh.jpg' },
  { name: 'rosemary', price: 250000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/rosemary.jpg' },
  { name: 'thyme', price: 280000, unit: 'kg', category: 'gia vị', image_url: '/images/ingredients/thyme.jpg' },

    { name: 'bánh tráng', price: 30000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/banh_trang.jpg' },
  { name: 'bột gạo', price: 18000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/bot_gao.jpg' },
  { name: 'bún', price: 12000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/bun.jpg' },
  { name: 'bánh phở', price: 15000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/banh_pho.jpg' },
  { name: 'phở khô', price: 18000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/banh_pho.jpg' },
  { name: 'xôi', price: 15000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/xoi.jpg' },
  { name: 'cơm', price: 12000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/com.jpg' },
  { name: 'gạo', price: 14000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/gao_luc.jpg' },
  { name: 'gạo lứt', price: 18000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/gao_luc.jpg' },
  { name: 'yến mạch', price: 45000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/yen_mach.jpg' },
  { name: 'quinoa', price: 90000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/quinoa.jpg' },

  { name: 'trứng', price: 3000, unit: 'quả', category: 'khác', image_url: '/images/ingredients/trung.jpg' },
  { name: 'pate', price: 120000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/pate.jpg' },
  { name: 'bơ', price: 70000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/bo.jpg' },
  { name: 'bơ đậu phộng', price: 90000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/bo_dau_phong.jpg' },

  { name: 'dầu ô liu', price: 180000, unit: 'lít', category: 'khác', image_url: '/images/ingredients/dau_o_liu.jpg' },
  { name: 'mật ong', price: 200000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/mat_ong.jpg' },
  { name: 'đường', price: 18000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/duong.jpg' },
  { name: 'sữa tươi', price: 28000, unit: 'lít', aliases: ['sữa bò tươi'], category: 'khác', image_url: '/images/ingredients/sua_tuoi.jpg' },
  { name: 'sữa nguyên kem', price: 28000, unit: 'lít', category: 'khác', image_url: '/images/ingredients/sua_tuoi.jpg' },
  
  { name: 'chuối', price: 18000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/chuoi.jpg' },
  { name: 'chuối tiêu', price: 20000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/chuoi.jpg' },

  { name: 'táo', price: 45000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/tao.jpg' },
  { name: 'táo xanh', price: 50000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/tao.jpg' },
  { name: 'táo đỏ', price: 55000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/tao.jpg' },

  { name: 'cam', price: 35000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/cam.jpg' },
  { name: 'cam sành', price: 30000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/cam.jpg' },
  { name: 'cam vàng', price: 45000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/cam.jpg' },

  { name: 'quýt', price: 32000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/quyt.jpg' },

  { name: 'dưa hấu', price: 12000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/dua_hau.jpg' },
  { name: 'dưa lưới', price: 45000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/dua_luoi.jpg' },

  { name: 'xoài', price: 30000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/xoai.jpg' },
  { name: 'xoài chín', price: 35000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/xoai.jpg' },
  { name: 'xoài xanh', price: 25000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/xoai.jpg' },

  { name: 'đu đủ', price: 12000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/du_du.jpg' },
  { name: 'thanh long', price: 22000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/thanh_long.jpg' },

  { name: 'dứa', price: 15000, unit: 'kg', aliases: ['dứa tươi'], category: 'trái cây', image_url: '/images/ingredients/dua.jpg' },
  { name: 'thơm', price: 15000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/dua.jpg' },

  { name: 'nho', price: 65000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/nho.jpg' },
  { name: 'nho xanh', price: 70000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/nho.jpg' },
  { name: 'nho đen', price: 75000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/nho.jpg' },

  { name: 'dâu tây', price: 180000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/dau_tay.jpg' },

  { name: 'bơ trái', price: 45000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/bo.jpg' },

  { name: 'lê', price: 50000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/le.jpg' },
  { name: 'mận', price: 40000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/man.jpg' },

  { name: 'chanh dây', price: 35000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/chanh_day.jpg' },

  { name: 'ổi', price: 18000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/oi.jpg' },

  { name: 'sầu riêng', price: 180000, unit: 'kg', category: 'trái cây', image_url: '/images/ingredients/sau_rieng.jpg' },
  { name: 'nước dùng', price: 50000, unit: 'kg', category: 'khác', image_url: '/images/ingredients/nuoc_dung.jpg' },
];

const seedIngredients = async () => {
  try {
    await connectDB();
    await Ingredient.deleteMany({});
    console.log('🧹 Đã xoá nguyên liệu cũ');

    await Ingredient.insertMany(ingredientsData);
    console.log(`✅ Đã seed ${ingredientsData.length} nguyên liệu`);

    process.exit(0);
  } catch (error) {
    console.error('❌ Lỗi seedIngredients:', error);
    process.exit(1);
  }
};

if (require.main === module) {
  seedIngredients();
}

seedIngredients.ingredientsData = ingredientsData;

module.exports = seedIngredients;
