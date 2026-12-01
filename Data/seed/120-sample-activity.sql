DECLARE @now datetime2(3) = SYSUTCDATETIME();
DECLARE @rentalPolicy int = (SELECT Id FROM #SeedPolicy WHERE Code='venue-rental');
DECLARE @ticketPolicy int = (SELECT Id FROM #SeedPolicy WHERE Code='ticketing');
CREATE TABLE #SeedRequest (Id int PRIMARY KEY);

INSERT dbo.HopDong(BTCId, SuKienId, LoaiPhi, TyLePhi, NoiDung, NgayKy, HieuLucTu, HieuLucDen, TrangThai)
SELECT OrganizerId, EventId, N'PhanTram', 5, N'Phí nền tảng bằng 5% doanh thu vé sau giảm giá.',
    DATEADD(day,-90,@now), DATEADD(day,-89,@now), DATEADD(day,365,@now), N'CoHieuLuc'
FROM #SampleEvent;

DECLARE @firstFavorite int = (SELECT EventId FROM #SampleEvent WHERE Position=4);
DECLARE @secondFavorite int = (SELECT EventId FROM #SampleEvent WHERE Position=5);
UPDATE t SET SuKienYeuThich=JSON_ARRAY(@firstFavorite), SuKienDaXem=JSON_ARRAY(@secondFavorite,@firstFavorite)
FROM dbo.TaiKhoan t JOIN #SampleAccount sa ON sa.Id=t.Id WHERE sa.Role=1;

DECLARE @n int = 1;
DECLARE @buyer int, @manager int, @renter int, @venue int, @rental int, @rent decimal(19,0);
DECLARE @rentalStart datetime2(3), @rentalEnd datetime2(3), @rentalState nvarchar(32);
DECLARE @event int, @session int, @staff int, @starts datetime2(3), @regularType int, @guestType int;
DECLARE @receipt datetime2(3), @checkedIn datetime2(3), @bookingDay date, @seat int, @guestSeat int;
DECLARE @voucher int, @order int, @line int, @hold int, @payment int, @ticket int, @guestTicket int, @contract int;
DECLARE @refund int, @settlement int, @amount decimal(19,0), @returnAmount decimal(19,0), @fee decimal(19,0);
DECLARE @transferState nvarchar(32), @summary nvarchar(max), @caseCode varchar(20);
WHILE @n <= 10
BEGIN
    SET @caseCode = CONCAT('VTS-', RIGHT(CONCAT('0', @n), 2));
    SELECT @buyer=Id FROM #SampleAccount WHERE Role=1 AND Position=@n;
    SELECT @manager=Id FROM #SampleAccount WHERE Role=4 AND Position=@n;
    SELECT @renter=Id FROM #SampleAccount WHERE Role=CASE WHEN @n%2=0 THEN 2 ELSE 1 END AND Position=@n;
    SELECT @venue=Id FROM #SampleVenue WHERE Position=@n;
    SELECT @rent=GiaThue FROM dbo.DiaDiem WHERE Id=@venue;
    SET @rentalStart = DATEADD(day,30+@n,@now);
    SET @rentalEnd = DATEADD(hour,6,@rentalStart);
    SET @rentalState = CASE WHEN @n IN (2,4) THEN N'ChoCoc' WHEN @n=6 THEN N'TuChoi'
        WHEN @n=8 THEN N'HetHan' WHEN @n=10 THEN N'DaHuy' ELSE N'ChoDuyet' END;
    INSERT dbo.YeuCauThue(TaiKhoanId, DiaDiemId, ThoiGianBatDau, ThoiGianKetThuc, TongTien, TienCoc, HanDatCoc, ChinhSachId,
        TrangThai, NguoiDuyetId, LyDoXuLy, NgayHuy, NgayTao)
    VALUES (@renter, @venue, @rentalStart, @rentalEnd, @rent, ROUND(@rent*0.30,0),
        CASE WHEN @rentalState=N'ChoCoc' THEN DATEADD(hour,24,@now) WHEN @rentalState=N'HetHan' THEN DATEADD(day,-1,@now) END,
        @rentalPolicy, @rentalState, CASE WHEN @rentalState<>N'ChoDuyet' THEN @manager END,
        CASE @rentalState WHEN N'ChoCoc' THEN N'Đã duyệt lịch. Vui lòng đặt cọc trong 24 giờ.'
            WHEN N'TuChoi' THEN N'Địa điểm cần thêm thời gian chuẩn bị thiết bị.'
            WHEN N'HetHan' THEN N'Đã hết thời hạn đặt cọc.' WHEN N'DaHuy' THEN N'Bên thuê thay đổi kế hoạch.' END,
        CASE WHEN @rentalState=N'DaHuy' THEN DATEADD(day,-1,@now) END, DATEADD(day,-3,@now));
    SET @rental=CONVERT(int,SCOPE_IDENTITY());
    INSERT #SeedRequest VALUES (@rental);
    IF @rentalState=N'ChoCoc'
        INSERT dbo.LichDatDiaDiem(DiaDiemId, YeuCauThueId, BatDau, KetThuc, LoaiLich, TrangThai)
        VALUES (@venue, @rental, @rentalStart, @rentalEnd, N'Thue', N'DangGiu');

    -- Reuse the physical seats across three past performances. Each receipt has its own settlement date.
    SELECT @event=EventId, @session=SessionId, @staff=StaffId, @starts=StartsAt,
        @regularType=StandardTypeId, @guestType=GuestTypeId
    FROM #SampleEvent WHERE Position=1+(@n-1)%3;
    SELECT @contract=Id FROM dbo.HopDong WHERE SuKienId=@event;
    SELECT @seat=Id FROM #SampleSeat WHERE Position=1+(@n-1)/3;
    SELECT @guestSeat=Id FROM #SampleSeat WHERE Position=5+(@n-1)/3;
    SET @receipt=DATEADD(day,-20+(@n-1)/3,@starts);
    SET @checkedIn=DATEADD(minute,-15+@n,@starts);
    SET @bookingDay=CONVERT(date,DATEADD(hour,7,@receipt));
    SET @amount=230000;
    SET @returnAmount=20000+@n*1000;
    SET @fee=FLOOR(@amount*0.05);

    INSERT dbo.Voucher(MaVoucher, SuKienId, LoaiGiam, GiaTri, GiaTriDonToiThieu, SoLuong, LuotMoiTaiKhoan,
        NguonTaiTro, NgayBatDau, NgayKetThuc, TrangThai)
    VALUES (CONCAT(@caseCode,'-20K'), CASE WHEN @n>3 THEN @event END, N'SoTien', 20000, 200000, 50, 1, N'BTC',
        DATEADD(day,-5,@receipt), CASE WHEN @n<=3 THEN DATEADD(day,30,@now) ELSE @starts END,
        CASE WHEN @n<=3 THEN N'HoatDong' ELSE N'HetHan' END);
    SET @voucher=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.DonHang(TaiKhoanId, SuatDienId, HopDongId, ChinhSachId, TienVe, TienGiam, PhiDichVu, PhiNenTang,
        TongTien, TrangThai, NgayTao, HanThanhToan)
    VALUES (@buyer, @session, @contract, @ticketPolicy, 250000, 20000, 0, @fee, @amount, N'HoanMotPhan',
        @receipt, DATEADD(minute,10,@receipt));
    SET @order=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.ChiTietDonHang(DonHangId, LoaiVeId, SoLuong, DonGia, ThanhTien)
    VALUES (@order, @regularType, 1, 250000, 250000);
    SET @line=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.GiuGhe(SuatDienId, GheId, ChiTietDonHangId, HetHan, TrangThai)
    VALUES (@session, @seat, @line, DATEADD(minute,10,@receipt), N'DaNha');
    SET @hold=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.SuDungVoucher(VoucherId, DonHangId, SoTienGiam, HetHanGiuLuot, DaChotLuc, TrangThai)
    VALUES (@voucher, @order, 20000, DATEADD(minute,10,@receipt), DATEADD(minute,2,@receipt), N'DaSuDung');
    INSERT dbo.GiaoDichThanhToan(DonHangId, MaDonNhaCungCap, MaGiaoDich, SoTienYeuCau, SoTienThucThu, PhuongThuc,
        TrangThai, NgayThanhToan, ChungTu)
    VALUES (@order, CONCAT(@caseCode,'-ORDER'), CONCAT(@caseCode,'-PAY'), @amount, @amount, N'PayOS',
        N'ThanhCong', DATEADD(minute,2,@receipt), N'Biên nhận thanh toán mô phỏng.');
    SET @payment=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.WebhookThanhToan(GiaoDichId, MaSuKienWebhook, NoiDungDaLoc, ThoiGianNhan, TrangThaiXuLy)
    VALUES (@payment, CONCAT(@caseCode,'-WEBHOOK'), N'{"demo":true}', DATEADD(minute,2,@receipt), N'DaXuLy');

    INSERT dbo.Ve(ChiTietDonHangId, GiuGheId, LoaiVeId, SuatDienId, GheId, MaVe, MaQR, TrangThai, NgayPhatHanh)
    VALUES (@line, @hold, @regularType, @session, @seat, CONCAT(@caseCode,'-VE'), CONVERT(varchar(48),CRYPT_GEN_RANDOM(24),2),
        N'DaHuy', DATEADD(minute,2,@receipt));
    SET @ticket=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.Ve(LoaiVeId, SuatDienId, GheId, MaVe, MaQR, TrangThai, NgayPhatHanh, DaCheckInLuc)
    VALUES (@guestType, @session, @guestSeat, CONCAT(@caseCode,'-MOI'), CONVERT(varchar(48),CRYPT_GEN_RANDOM(24),2),
        N'DaCheckIn', DATEADD(day,-5,@starts), @checkedIn);
    SET @guestTicket=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.VeMoi(VeId, HoTenKhachMoi, Email, TaiKhoanNhanId, DaNhanLuc, TrangThai)
    SELECT @guestTicket, HoTen, Email, Id, DATEADD(day,-5,@starts), N'DaNhan' FROM dbo.TaiKhoan WHERE Id=@buyer;
    INSERT dbo.NhatKyCheckIn(VeId, NhanVienId, ThoiGianQuet, KetQua, HinhThuc)
    VALUES (@guestTicket, @staff, @checkedIn, N'ThanhCong', N'QuetQR');

    INSERT dbo.YeuCauHoanTien(TaiKhoanId, GiaoDichId, VeId, KhoaChongLap, SoTienYeuCau, SoTienDuyet, LoaiYeuCau,
        LyDo, TrangThai, NgayYeuCau, NguoiDuyetId, NgayDuyet)
    VALUES (@buyer, @payment, @ticket, CONCAT(@caseCode,'-REFUND'), @amount, @returnAmount, N'Tự hủy vé · xét điều khoản',
        N'Khách thay đổi lịch và được duyệt hoàn một phần theo thỏa thuận.', N'HoanTat',
        DATEADD(day,-10,@starts), @manager, DATEADD(day,-9,@starts));
    SET @refund=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.GiaoDichHoanTien(YeuCauHoanTienId, KhoaChongLap, MaGiaoDichHoan, SoTien, TrangThai, NgayXuLy, ChungTu)
    VALUES (@refund, CONCAT(@caseCode,'-REFUND-KEY'), CONCAT(@caseCode,'-REFUNDED'), @returnAmount, N'ThanhCong',
        DATEADD(day,-8,@starts), N'Chứng từ hoàn tiền mô phỏng.');

    SET @transferState=CASE @n%4 WHEN 0 THEN N'ChoChuyen' WHEN 1 THEN N'ThanhCong' WHEN 2 THEN N'DangChuyen' ELSE N'ThatBai' END;
    SET @summary=(SELECT DATEADD(day,4,@starts) AS lockedAt, N'Dữ liệu đối soát mẫu.' AS basis,
        JSON_QUERY((SELECT @order AS orderId, @payment AS paymentId, @contract AS contractId, @amount AS receipt,
            @amount AS ticketRevenue, @returnAmount AS refunded, @fee AS platformFee, 0 AS serviceFee FOR JSON PATH)) AS entries
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    INSERT dbo.DoiSoat(SuKienId, PhienBan, TuNgay, DenNgay, TongDoanhThu, TongTienHoan, PhiNenTang, TienDieuChinh,
        TienBTCNhan, ChiTietDoiSoat, HanXacNhan, NguoiDuyetId, NgayDuyet, TrangThai)
    VALUES (@event, 1, @bookingDay, @bookingDay, @amount, @returnAmount, @fee, 0, @amount-@returnAmount-@fee,
        @summary, DATEADD(day,6,@starts), @manager, DATEADD(day,7,@starts),
        CASE WHEN @transferState=N'ThanhCong' THEN N'HoanTat' ELSE N'ChoGiaiNgan' END);
    SET @settlement=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.GiaiNgan(DoiSoatId, KhoaChongLap, MaGiaoDich, SoTien, TrangThai, NgayGiaiNgan, ChungTu)
    VALUES (@settlement, CONCAT(@caseCode,'-PAYOUT-KEY'),
        CASE WHEN @transferState=N'ThanhCong' THEN CONCAT(@caseCode,'-PAYOUT') END, @amount-@returnAmount-@fee,
        @transferState, CASE WHEN @transferState=N'ThanhCong' THEN DATEADD(day,8,@starts) END,
        CASE WHEN @transferState=N'ThanhCong' THEN N'Chứng từ giải ngân mô phỏng.' END);

    INSERT dbo.DanhGia(TaiKhoanId, SuKienId, SoSao, BinhLuan, NgayDanhGia, TrangThai)
    VALUES (@buyer, @event, CASE @n%3 WHEN 0 THEN 3 WHEN 1 THEN 5 ELSE 4 END,
        CASE @n%3 WHEN 0 THEN N'Nên bổ sung biển chỉ đường tại cổng.'
            WHEN 1 THEN N'Chương trình đúng giờ, khâu đón khách rất thuận tiện.'
            ELSE N'Không gian dễ tìm, phần giao lưu có thể kéo dài thêm.' END,
        DATEADD(day,1,@starts), CASE WHEN @n=10 THEN N'ChoDuyet' WHEN @n=9 THEN N'DaAn' ELSE N'CongKhai' END);
    INSERT dbo.KhieuNai(TaiKhoanId, YeuCauThueId, TieuDe, NoiDung, TrangThai, NguoiXuLyId, NgayTao, KetQuaXuLy)
    VALUES (@renter, @rental, CASE @n%3 WHEN 0 THEN N'Kiểm tra tiện ích' WHEN 1 THEN N'Xác nhận thời gian sử dụng'
            ELSE N'Hỗ trợ thông tin đặt cọc' END,
        N'Vui lòng kiểm tra lại chi tiết trên hồ sơ thuê và phản hồi qua ứng dụng.',
        CASE @n%3 WHEN 0 THEN N'DaGiaiQuyet' WHEN 1 THEN N'ChoXuLy' ELSE N'DangXuLy' END,
        CASE WHEN @n%3<>1 THEN @manager END, DATEADD(day,-1,@now),
        CASE WHEN @n%3=0 THEN N'Đã gửi hướng dẫn vào phần trao đổi của hồ sơ.' END);
    INSERT dbo.ThongBao(TaiKhoanId, TieuDe, NoiDung, LoaiThongBao, KenhGui, TrangThaiGui, DaDoc, NgayTao, NgayGui)
    VALUES (@buyer, N'Đã cập nhật đơn vé', CONCAT(N'Xem trạng thái hoàn tiền trên đơn #',@order,N'.'), N'refund',
        N'TrongUngDung', N'DaGui', @n%2, DATEADD(day,-8,@starts), DATEADD(day,-8,@starts));
    INSERT dbo.NhatKyHeThong(TaiKhoanId, HanhDong, DoiTuong, DoiTuongId, ThoiGian, DuLieuThayDoi)
    VALUES (@manager, N'Duyệt yêu cầu hoàn tiền', N'YeuCauHoanTien', @refund, DATEADD(day,-9,@starts),
        N'{"note":"Đã kiểm tra và duyệt hoàn một phần theo hồ sơ mẫu."}');

    SET @n += 1;
END;
