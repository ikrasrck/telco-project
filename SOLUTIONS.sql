
-- 1. TARIFF-BASED CUSTOMER QUERIES

-- 1.1 'Kobiye Destek' tarifesine abone olan müşterileri listeleyin.
SELECT c.NAME, c.CITY, t.NAME as TARIFF_NAME
FROM CUSTOMERS c
JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
WHERE t.NAME = 'Kobiye Destek';

/* Açıklama: Bu sorgu, müşteri bilgilerini içeren CUSTOMERS tablosu ile tarife detaylarını içeren TARIFFS tablosunu TARIFF_ID üzerinden birleştirir (JOIN). 
Filtreleme kısmında (WHERE), tarife adı tam olarak 'Kobiye Destek' olan kayıtlar seçilerek sadece ilgili kitleye ulaşılır. 
Sonuç kümesi, bu spesifik tarifeyi kullanan müşterilerin isimlerini ve şehirlerini net bir şekilde raporlar.
*/


-- 1.2 Bu tarifeye abone olan en yeni müşteriyi bulun.
SELECT * FROM (
    SELECT c.NAME, c.SIGNUP_DATE
    FROM CUSTOMERS c
    JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
    WHERE t.NAME = 'Kobiye Destek'
    ORDER BY c.SIGNUP_DATE DESC
)
WHERE ROWNUM = 1;

/* Açıklama: Bu senaryoda, 'Kobiye Destek' tarifesindeki müşteriler kayıt tarihlerine (SIGNUP_DATE) göre yeniden eskiye doğru sıralanmıştır (ORDER BY DESC). 
Oracle veritabanı yapısına uygun olarak, en üstteki yani en güncel tarihli kaydı çekmek için dış bir sorgu ile ROWNUM = 1 filtresi uygulanmıştır. 
Bu yaklaşım, ilgili tarife grubuna katılan son kullanıcının kim olduğunu ve ne zaman katıldığını kesin olarak belirlememizi sağlar.
*/

-- 2. TARIFF DISTRIBUTION (Tarife Dağılımı)


-- 2.1 Müşteriler arasındaki tarifelerin dağılımını bulun.
SELECT t.NAME AS TARIFF_NAME, COUNT(c.CUSTOMER_ID) AS TOTAL_CUSTOMERS
FROM TARIFFS t
LEFT JOIN CUSTOMERS c ON t.TARIFF_ID = c.TARIFF_ID
GROUP BY t.NAME
ORDER BY TOTAL_CUSTOMERS DESC;

/* Açıklama: Bu sorgu, her bir tarifeye kayıtlı toplam müşteri sayısını hesaplayarak müşteri tabanının genel tarife dağılımini analiz eder. 
Tablolar LEFT JOIN komutu ile birleştirilmiştir; bu sayede henüz hiçbir müşterisi olmayan yeni tarifeler de sıfır (0) değeriyle raporda görünür. 
Elde edilen veriler GROUP BY fonksiyonu ile tarife ismine göre kümelenmiş ve en çok tercih edilenden en aza doğru mantıklı bir sıraya sokulmuştur.
*/



-- 3. CUSTOMER SIGNUP ANALYSIS 


-- 3.1 Kayıt olan en eski müşterileri belirleyin. (İpucu: En eski müşterilerin ID'si en düşük olmayabilir).
SELECT CUSTOMER_ID, NAME, SIGNUP_DATE
FROM CUSTOMERS
WHERE SIGNUP_DATE = (SELECT MIN(SIGNUP_DATE) FROM CUSTOMERS);

/* Açıklama: Bu sorguda amaç, sisteme ilk kayıt olan müşterileri ID numarasına aldanmadan, tamamen sistemdeki gerçek tarih verisine dayanarak tespit etmektir. 
Bunun için iç içe yazılan bir alt sorgu (subquery) kullanılmış ve önce sistemdeki en eski kayıt tarihi MIN(SIGNUP_DATE) fonksiyonu ile bulunmuştur. 
Ardından ana sorgu, bu spesifik tarih değerine eşit olan tüm müşterileri getirerek, sisteme ilk giren öncü kullanıcıları kesin olarak listelemiştir.
*/


-- 3.2 Bu en eski müşterilerin farklı şehirlere göre dağılımını, her bir şehir için toplam sayıyı içerecek şekilde bulun.
SELECT CITY, COUNT(CUSTOMER_ID) AS CUSTOMER_COUNT
FROM CUSTOMERS
WHERE SIGNUP_DATE = (SELECT MIN(SIGNUP_DATE) FROM CUSTOMERS)
GROUP BY CITY
ORDER BY CUSTOMER_COUNT DESC;

/* Açıklama: Bu analiz, sisteme en ilk kayıt olan öncü müşterilerin hangi şehirlerden katılım sağladığını coğrafi olarak ölçmektedir. 
Bir önceki soruda kullandığımız en eski tarihi bulma alt sorgusu burada da filtre (WHERE) olarak kullanılmış ve sadece ilk müşteriler veri setinde bırakılmıştır. 
Sonrasında bu kitle GROUP BY CITY komutu ile şehirlere göre gruplanarak, erken benimseyenlerin (early adopters) en yoğun olduğu lokasyonlar ortaya çıkarılmıştır.
*/


-- 4. MISSING MONTHLY RECORDS


-- 4.1 İnsert hatası yüzünden aylık kaydı eksik olan müşterilerin ID'lerini belirleyin.
SELECT c.CUSTOMER_ID, c.NAME
FROM CUSTOMERS c
LEFT JOIN MONTHLY_STATS m ON c.CUSTOMER_ID = m.CUSTOMER_ID
WHERE m.CUSTOMER_ID IS NULL;

/* Açıklama: Bu sorgu, ana müşteri tablosu ile aylık istatistik tablosunu LEFT JOIN komutu kullanarak dıştan birleştirir. 
WHERE koşulunda aylık istatistik tarafı boş (NULL) olan kayıtlar filtrelenerek, faturası kesilmemiş veya sistemsel hatadan dolayı verisi eksik girilmiş müşteriler tespit edilir. 
Bu sayede kullanım verisi eksik olan kullanıcıların ID ve isim listesi nokta atışı bir şekilde çıkarılmış olur.
*/


-- 4.2 Bu eksik müşterilerin şehirlere göre dağılımını bulun.
SELECT c.CITY, COUNT(c.CUSTOMER_ID) AS MISSING_RECORD_COUNT
FROM CUSTOMERS c
LEFT JOIN MONTHLY_STATS m ON c.CUSTOMER_ID = m.CUSTOMER_ID
WHERE m.CUSTOMER_ID IS NULL
GROUP BY c.CITY
ORDER BY MISSING_RECORD_COUNT DESC;

/* Açıklama: Burada bir önceki sorgudaki eksik veri tespit etme mantığı korunmuş, ancak sonuçlar şehir bazında gruplanarak (GROUP BY CITY) daha geniş çaplı bir rapor elde edilmiştir. 
Toplam eksik kayıt sayısı her bir bölge için COUNT fonksiyonu ile sayılarak sorunun coğrafi boyutu ve dağılımı ölçülmüştür. 
Elde edilen veri seti azalan sırada listelenerek (ORDER BY DESC), sistemsel hatadan en çok etkilenen lokasyonlar önceliklendirilmiştir.
*/



-- 5. USAGE ANALYSIS

-- 5.1 İnternet limitinin en az %75'ini kullanan müşterileri bulun.
SELECT c.NAME, m.DATA_USAGE, t.DATA_LIMIT
FROM CUSTOMERS c
JOIN MONTHLY_STATS m ON c.CUSTOMER_ID = m.CUSTOMER_ID
JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
WHERE m.DATA_USAGE >= (t.DATA_LIMIT * 0.75);

/* Açıklama: Bu analizde müşteri, kullanım istatistikleri ve tarife tabloları birbirine bağlanarak her abonenin kendi tarife limitiyle o ayki güncel kullanımı eşleştirilmiştir. 
Filtreleme şartında, müşterinin veri kullanımı kendi tarife limitinin matematiksel olarak yüzde 75'i ile kıyaslanarak riskli gruba girenler çekilmiştir. 
Böylece kota aşım sınırına yaklaşan müşteriler belirlenerek potansiyel üst paket satışı (upsell) veya bilgilendirme SMS'leri için hedef kitle oluşturulmuştur.
*/


-- 5.2 Paket limitlerinin tamamını (internet, dakika, SMS) tüketen müşterileri belirleyin.
SELECT c.NAME, t.NAME AS TARIFF_NAME
FROM CUSTOMERS c
JOIN MONTHLY_STATS m ON c.CUSTOMER_ID = m.CUSTOMER_ID
JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
WHERE m.DATA_USAGE >= t.DATA_LIMIT
  AND m.MINUTE_USAGE >= t.MINUTE_LIMIT
  AND m.SMS_USAGE >= t.SMS_LIMIT;

/* Açıklama: Bu kritik sorgu, müşterilerin internet, dakika ve SMS kullanımlarının tamamını kendi tarifelerindeki üst sınırlarla aynı anda karşılaştırmaktadır. 
WHERE bloğunda mantıksal AND operatörleri kullanılarak, sadece üç kullanım kategorisinde de limitini dolduran veya aşan spesifik kullanıcılar hedeflenmiştir. 
Bu sayede paketini tamamen tüketen ve acil ek paket ihtiyacı duyan müşteriler başarıyla izole edilmiş ve raporlanmıştır.
*/



-- 6. PAYMENT ANALYSIS 

-- 6.1 Ödenmemiş ücretleri olan müşterileri bulun.
SELECT c.NAME, m.PAYMENT_STATUS, t.MONTHLY_FEE
FROM CUSTOMERS c
JOIN MONTHLY_STATS m ON c.CUSTOMER_ID = m.CUSTOMER_ID
JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
WHERE m.PAYMENT_STATUS = 'UNPAID';

/* Açıklama: Finansal takibe yönelik olan bu sorgu, müşteri ve istatistik tablolarını kesiştirerek abonelerin o ayki ödeme durumlarını (PAYMENT_STATUS) denetler. 
Sadece ödenmemiş (UNPAID) statüsündeki kayıtlar filtrelenerek borçlu müşterilerin listesi ve tahsil edilmesi gereken tarife ücretleri ekrana getirilir. 
Bu çıktı, tahsilat departmanı veya otomatik fatura ödeme hatırlatma sistemleri (CRM) için doğrudan aksiyon alınabilir bir veritabanı sağlar.
*/


-- 6.2 Tüm ödeme durumlarının farklı tarifelere göre dağılımını bulun.
SELECT t.NAME AS TARIFF_NAME, m.PAYMENT_STATUS, COUNT(c.CUSTOMER_ID) AS CUSTOMER_COUNT
FROM CUSTOMERS c
JOIN MONTHLY_STATS m ON c.CUSTOMER_ID = m.CUSTOMER_ID
JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
GROUP BY t.NAME, m.PAYMENT_STATUS
ORDER BY t.NAME, m.PAYMENT_STATUS;

/* Açıklama: Bu makro seviyedeki sorgu, abonelerin ödeme alışkanlıklarının tarifelere göre nasıl bir eğilim gösterdiğini anlamak için çoklu gruplama işlemi uygular. 
Her bir tarife kategorisi kendi içindeki ödeme durumlarıyla (ödendi, ödenmedi vb.) eşleştirilmiş ve bu durumdaki toplam kişi sayısı COUNT ile saptanmıştır. 
Ortaya çıkan tablo finansal risk analizi yapmaya, gelir tahminlemeye ve hangi tarife kitlesinin finansal olarak daha düzenli olduğunu belirlemeye yarar.
*/