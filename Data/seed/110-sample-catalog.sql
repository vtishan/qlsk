DECLARE @now datetime2(3) = SYSUTCDATETIME();
DECLARE @today date = CONVERT(date, DATEADD(hour, 7, @now));
DECLARE @evening datetime2(3) = DATEADD(hour, 12, CONVERT(datetime2(3), @today));
DECLARE @admin int = (SELECT Id FROM #SeedAccount WHERE Code='admin');

-- The position connects each organizer and staff assignment to its event.
CREATE TABLE #SeedOrganizer(Code varchar(30) PRIMARY KEY, Id int NOT NULL);
CREATE TABLE #SampleEvent (
    Position int PRIMARY KEY, EventId int NOT NULL, SessionId int NOT NULL, VenueId int NOT NULL,
    ZoneId int NOT NULL, OrganizerId int NOT NULL, AccountId int NOT NULL, StaffId int NOT NULL,
    StartsAt datetime2(3) NOT NULL, StandardTypeId int NULL, GuestTypeId int NULL
);
CREATE TABLE #SampleVenue (Position int PRIMARY KEY, Id int NOT NULL, ZoneId int NOT NULL);
CREATE TABLE #SampleSeat (Position int PRIMARY KEY, Id int NOT NULL);

DECLARE @catalog TABLE (
    Position int PRIMARY KEY, Category nvarchar(120), Venue nvarchar(200), Address nvarchar(300),
    Organizer nvarchar(200), EventName nvarchar(200), Image varchar(80), VenuePosition int, DayOffset int
);
INSERT @catalog VALUES
(1,N'Âm nhạc',N'Nhà hát Ánh Sao',N'Quận 1, TP. Hồ Chí Minh',N'Sài Gòn Live',N'Giai điệu mùa thu','concert.webp',1,-42),
(2,N'Nghệ thuật',N'Studio Gió Hồ Tây',N'Tây Hồ, Hà Nội',N'Nhóm Nghệ thuật Mộc',N'Triển lãm Chạm vào ký ức','art.webp',1,-35),
(3,N'Workshop',N'Vườn Sông Hàn',N'Hải Châu, Đà Nẵng',N'Xưởng Sáng tạo Ánh Sáng',N'Kể chuyện bằng ảnh','workshop.webp',1,-28),
(4,N'Hội nghị',N'Hội trường Bình Minh',N'Ninh Kiều, Cần Thơ',N'Diễn đàn Sáng tạo Việt',N'Diễn đàn thiết kế cộng đồng','conference.webp',1,9),
(5,N'Thể thao',N'Nhà thi đấu Phương Nam',N'Tân Bình, TP. Hồ Chí Minh',N'Câu lạc bộ Khỏe Mỗi Ngày',N'Giao lưu thể thao cuối tuần','nha-thi-dau-quan-khu-7.webp',2,12),
(6,N'Sân khấu',N'Sân khấu Bến Thành',N'Quận 1, TP. Hồ Chí Minh',N'Đoàn Kịch Sân Ga',N'Đêm kịch Chuyến tàu cuối','theatre.webp',1,16),
(7,N'Văn hóa',N'Nhà văn hóa Trăng Rằm',N'Huế, TP. Huế',N'Mạng lưới Văn hóa Trẻ',N'Đêm văn hóa Phố và người','dance.webp',2,21),
(8,N'Cộng đồng',N'Không gian Hạt Mầm',N'Quận 3, TP. Hồ Chí Minh',N'Nhóm Hạt Mầm Xanh',N'Ngày hội Sống xanh','venue.webp',8,24),
(9,N'Giáo dục',N'Trung tâm Kết Nối',N'Cầu Giấy, Hà Nội',N'Nhóm Dạy và Học Mở',N'Tọa đàm Kỹ năng học tập','conference.webp',9,28),
(10,N'Ẩm thực',N'Sân vườn Nắng Mai',N'Thủ Đức, TP. Hồ Chí Minh',N'Bếp Việt Cuối Tuần',N'Gặp gỡ đầu bếp trẻ','workshop.webp',10,32);

INSERT dbo.DanhMucSuKien(TenDanhMuc, MoTa, TrangThai)
SELECT c.Category, CONCAT(N'Khám phá sự kiện ', LOWER(c.Category), N'.'), N'Hien'
FROM @catalog c
WHERE NOT EXISTS (SELECT 1 FROM dbo.DanhMucSuKien d WHERE d.TenDanhMuc=c.Category);
IF (SELECT COUNT(*) FROM dbo.DanhMucSuKien) <> 10
    THROW 51000, N'Bộ dữ liệu mẫu cần các danh mục mặc định của QLSK.', 1;

INSERT dbo.ChinhSach(TenChinhSach, NoiDung, PhienBan, NgayHieuLuc, TrangThai)
SELECT Title, Body, 1, DATEADD(day, DayOffset, @today), State
FROM (VALUES
    (N'Hướng dẫn đổi lịch', N'Tra cứu lịch mới trong thông báo của sự kiện.', -21, N'CoHieuLuc'),
    (N'Bảo mật thông tin', N'Chỉ sử dụng thông tin khách cho mục đích vận hành sự kiện.', -30, N'CoHieuLuc'),
    (N'Tiếp cận địa điểm', N'Liên hệ quầy hỗ trợ để được hướng dẫn lối vào phù hợp.', -14, N'CoHieuLuc'),
    (N'Tiếp nhận hỗ trợ', N'Cung cấp mã đơn hoặc mã hồ sơ để tra cứu.', -14, N'CoHieuLuc'),
    (N'Quy định cho khách mời', N'Vui lòng nhận vé trên tài khoản trước khi tới địa điểm.', 14, N'Nhap'),
    (N'Hướng dẫn gửi xe cũ', N'Bản lưu hướng dẫn gửi xe theo địa điểm.', -60, N'HetHan')
) p(Title, Body, DayOffset, State);

INSERT dbo.CauHinhHeThong(Khoa, GiaTri, MoTa, NgayCapNhat, NguoiCapNhatId)
SELECT SettingKey, SettingValue, Description, @now, @admin
FROM (VALUES
    (N'demo.name', N'Bộ dữ liệu vtishan', N'Tên bộ dữ liệu mẫu'),
    (N'demo.locale', N'vi-VN', N'Ngôn ngữ của bộ dữ liệu mẫu'),
    (N'demo.currency', N'VND', N'Đơn vị tiền của các giao dịch minh họa'),
    (N'demo.timeZone', N'Asia/Ho_Chi_Minh', N'Múi giờ của lịch minh họa'),
    (N'demo.contact', N'demo@qlsk.test', N'Địa chỉ liên lạc minh họa'),
    (N'demo.version', N'1', N'Phiên bản bộ dữ liệu mẫu')
) s(SettingKey, SettingValue, Description);

DECLARE @n int = 1;
DECLARE @venueId int, @zoneId int, @clusterId int, @capacity int, @seat int, @seatCount int;
WHILE @n <= 10
BEGIN
    SET @seatCount = CASE @n WHEN 1 THEN 8 WHEN 2 THEN 2 ELSE 0 END;
    SET @capacity = CASE WHEN @seatCount > 0 THEN @seatCount ELSE 40 + @n * 10 END;
    INSERT dbo.DiaDiem(TenDiaDiem, DiaChi, SucChua, GiaThue, TienIch, TrangThai)
    SELECT Venue, Address, @capacity, 2000000 + @n * 350000,
        CASE WHEN @n IN (3,10) THEN N'Sân vườn, bãi đỗ xe, wifi' ELSE N'Máy chiếu, điều hòa, wifi, âm thanh' END, N'HoatDong'
    FROM @catalog WHERE Position=@n;
    SET @venueId = CONVERT(int, SCOPE_IDENTITY());
    INSERT dbo.KhuVuc(DiaDiemId, TenKhuVuc, SucChua)
    VALUES (@venueId, CASE WHEN @n IN (3,10) THEN N'Sân vườn' ELSE N'Khu vực chính' END, @capacity);
    SET @zoneId = CONVERT(int, SCOPE_IDENTITY());
    INSERT #SampleVenue VALUES (@n, @venueId, @zoneId);

    INSERT dbo.CumGhe(KhuVucId, TenCum, LoaiCum, SoCho)
    VALUES (@zoneId, N'Cặp ghế A01–A02', N'GheDoi', 2);
    SET @clusterId = CONVERT(int, SCOPE_IDENTITY());
    SET @seat = 1;
    WHILE @seat <= @seatCount
    BEGIN
        INSERT dbo.Ghe(KhuVucId, CumGheId, MaGhe, LoaiGhe, TrangThai)
        VALUES (@zoneId, CASE WHEN @n=2 THEN @clusterId END, CONCAT(N'A0', @seat),
            CASE WHEN @n=2 THEN N'GheDoi' ELSE N'GheDon' END, N'SuDung');
        INSERT #SampleSeat VALUES (CASE WHEN @n=2 THEN 8 ELSE 0 END + @seat, CONVERT(int, SCOPE_IDENTITY()));
        SET @seat += 1;
    END;
    SET @n += 1;
END;

DECLARE @owner int, @staff int, @manager int, @organizerId int, @eventId int, @versionId int, @sessionId int;
DECLARE @name nvarchar(200), @description nvarchar(max), @categoryId int, @image varchar(150);
DECLARE @start datetime2(3), @end datetime2(3), @saleStart datetime2(3), @saleEnd datetime2(3);
DECLARE @eventState nvarchar(32), @versionState nvarchar(32), @sessionState nvarchar(32);
DECLARE @content nvarchar(max), @layout nvarchar(max), @regularType int, @guestType int;
SET @n = 1;
WHILE @n <= 10
BEGIN
    SELECT @owner=Id FROM #SampleAccount WHERE Role=2 AND Position=@n;
    SELECT @staff=Id FROM #SampleAccount WHERE Role=3 AND Position=@n;
    SELECT @manager=Id FROM #SampleAccount WHERE Role=4 AND Position=@n;
    INSERT dbo.HoSoBTC(TaiKhoanId, TenToChuc, NguoiDaiDien, MaSoThue, DiaChi, ThongTinLienHe,
        TrangThai, NgayNop, HanDuyet, NguoiDuyetId, NgayDuyet)
    SELECT t.Id, c.Organizer, t.HoTen, NULL, c.Address, t.Email, N'DaDuyet',
        DATEADD(day,-95,@now), DATEADD(day,-88,@now), @manager, DATEADD(day,-92,@now)
    FROM @catalog c JOIN dbo.TaiKhoan t ON t.Id=@owner WHERE c.Position=@n;
    SET @organizerId = CONVERT(int, SCOPE_IDENTITY());
    INSERT #SeedOrganizer VALUES (CONVERT(varchar(30), @n), @organizerId);

    SELECT @name=c.EventName, @categoryId=d.Id, @image=CONCAT('/assets/images/', c.Image),
        @start=DATEADD(day,c.DayOffset,@evening), @venueId=v.Id, @zoneId=v.ZoneId
    FROM @catalog c JOIN dbo.DanhMucSuKien d ON d.TenDanhMuc=c.Category
    JOIN #SampleVenue v ON v.Position=c.VenuePosition WHERE c.Position=@n;
    SELECT @capacity=SucChua FROM dbo.KhuVuc WHERE Id=@zoneId;
    SET @end = DATEADD(hour, 2, @start);
    SET @saleStart = DATEADD(day, -35, @start);
    SET @saleEnd = DATEADD(hour, -1, @start);
    SET @eventState = CASE WHEN @n<=3 THEN N'HoanTat' WHEN @n<=7 THEN N'DangMoBan' WHEN @n=8 THEN N'Hoan' WHEN @n=9 THEN N'ChoDuyet' ELSE N'Nhap' END;
    SET @versionState = CASE WHEN @n<=8 THEN N'DaDuyet' WHEN @n=9 THEN N'ChoDuyet' ELSE N'Nhap' END;
    SET @sessionState = CASE WHEN @n<=3 THEN N'HoanTat' WHEN @n<=7 THEN N'DangMoBan' WHEN @n=8 THEN N'Hoan' ELSE N'Nhap' END;
    SET @description = CONCAT(@name, N' là chương trình của ', (SELECT Organizer FROM @catalog WHERE Position=@n),
        N'. Khách có thể xem lịch, địa điểm và thông tin tham dự tại trang sự kiện.');
    INSERT dbo.SuKien(BTCId, DanhMucId, TenSuKien, MoTa, AnhBia, TrangThai, NgayTao, ChoPhepTuHuyVe, HanHoanKhiHoan)
    VALUES (@organizerId, @categoryId, @name, @description, @image, @eventState, DATEADD(day,-90,@now),
        1, CASE WHEN @n=8 THEN DATEADD(day,7,@now) END);
    SET @eventId = CONVERT(int, SCOPE_IDENTITY());
    SET @content = (SELECT @name AS [name], @categoryId AS categoryId, @description AS [description],
        @image AS [image], N'18:30 Đón khách · 19:00 Bắt đầu · 21:00 Kết thúc' AS program,
        N'Ban tổ chức và các khách mời của chương trình' AS participants,
        N'Xuất trình mã QR tại cổng vào.' AS rules, N'Điều kiện hoàn vé theo chính sách đặt vé.' AS policy,
        CAST(1 AS bit) AS allowRefund FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    INSERT dbo.PhienBanSuKien(SuKienId, SoPhienBan, LoaiYeuCau, NoiDung, LyDo, TrangThaiDuyet,
        NguoiGuiId, NgayGui, NguoiDuyetId, NgayDuyet, KetQuaDuyet)
    VALUES (@eventId, 1, N'TaoMoi', @content, N'Đề nghị duyệt nội dung chương trình.', @versionState,
        @owner, CASE WHEN @n<=8 THEN DATEADD(day,-88,@now) WHEN @n=9 THEN DATEADD(day,-1,@now) END,
        CASE WHEN @n<=8 THEN @manager END, CASE WHEN @n<=8 THEN DATEADD(day,-85,@now) END,
        CASE WHEN @n<=8 THEN N'Đã duyệt nội dung và lịch tổ chức.' END);
    SET @versionId = CONVERT(int, SCOPE_IDENTITY());
    IF @n<=8 UPDATE dbo.SuKien SET PhienBanCongKhaiId=@versionId WHERE Id=@eventId;

    SET @layout = (SELECT CONCAT(N'Suất chính · ', @name) AS [name], CONVERT(varchar(12),@versionId) AS versionId,
        JSON_QUERY((SELECT Id, TenKhuVuc AS [name], SucChua AS capacity
            FROM dbo.KhuVuc WHERE Id=@zoneId FOR JSON PATH)) AS zones FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    INSERT dbo.SuatDien(SuKienId, DiaDiemId, ThoiGianBatDau, ThoiGianKetThuc, ThoiGianMoBan, ThoiGianDongBan, SoDoChot, SucChua, TrangThai)
    VALUES (@eventId, @venueId, @start, @end, @saleStart, @saleEnd, @layout, @capacity, @sessionState);
    SET @sessionId = CONVERT(int, SCOPE_IDENTITY());

    SET @regularType = NULL;
    SET @guestType = NULL;
    IF @n<=7
    BEGIN
        INSERT dbo.LoaiVe(SuatDienId, KhuVucId, TenLoaiVe, NhomVe, GiaVe, SoLuong, QuyenLoi, BatDauBan, KetThucBan)
        VALUES (@sessionId, @zoneId, CASE WHEN @n BETWEEN 4 AND 6 THEN N'Vé miễn phí' ELSE N'Vé tiêu chuẩn' END,
            N'TieuChuan', CASE WHEN @n BETWEEN 4 AND 6 THEN 0 ELSE 250000 END,
            CASE WHEN @n<=3 THEN 4 ELSE @capacity END, N'Chỗ ngồi theo sơ đồ sự kiện.', @saleStart, @saleEnd);
        SET @regularType = CONVERT(int, SCOPE_IDENTITY());
    END;
    IF @n<=3
    BEGIN
        INSERT dbo.LoaiVe(SuatDienId, KhuVucId, TenLoaiVe, NhomVe, GiaVe, SoLuong, QuyenLoi, BatDauBan, KetThucBan)
        VALUES (@sessionId, @zoneId, N'Vé khách mời', N'VeMoi', 0, 4, N'Chỗ dành cho khách mời.', @saleStart, @saleEnd);
        SET @guestType = CONVERT(int, SCOPE_IDENTITY());
    END;

    INSERT #SampleEvent VALUES (@n, @eventId, @sessionId, @venueId, @zoneId, @organizerId,
        @owner, @staff, @start, @regularType, @guestType);
    INSERT dbo.PhanCongSuKien(SuKienId, SuatDienId, TaiKhoanId, NguoiPhanCongId, LoaiQuyen, NgayPhanCong, TrangThai)
    VALUES (@eventId, @sessionId, @staff, @owner, N'checkin.scan', DATEADD(day,-84,@now), N'DangHieuLuc');
    IF @n<=8
        INSERT dbo.LichDatDiaDiem(DiaDiemId, SuatDienId, BatDau, KetThuc, LoaiLich, TrangThai)
        VALUES (@venueId, @sessionId, @start, @end, N'SuatDien', CASE WHEN @n=8 THEN N'DaHuy' ELSE N'DaXacNhan' END);
    INSERT dbo.Banner(TieuDe, HinhAnh, DuongDan, ThuTu, TrangThai)
    VALUES (@name, @image, CONCAT('#event/',@eventId), @n, CASE WHEN @n BETWEEN 4 AND 8 THEN N'Hien' ELSE N'An' END);
    SET @n += 1;
END;
