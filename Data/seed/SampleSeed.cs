using Microsoft.AspNetCore.DataProtection;
using Microsoft.EntityFrameworkCore;
using QLSK.Common.Data;
using QLSK.Domain.Entities;
using QLSK.Domain.Enums;
using QLSK.Features.Accounts;

namespace QLSK.Data.Seed;

internal static class SampleSeed
{
    internal static async Task Run(IServiceProvider services, AppDbContext db, IConfiguration config)
    {
        const string key = "QLSK.SampleSeedVersion";
        await using var tx = await db.Database.BeginTransactionAsync();
        await SqlOperations.Lock(db, "qlsk:demo-seed", CancellationToken.None);
        if (await DatabaseSetup.Version(db, key) >= 1)
        {
            Console.WriteLine("Cơ sở dữ liệu đã có bộ dữ liệu mẫu vtishan.");
            return;
        }

        if (await db.Database.SqlQueryRaw<int>("""
            SELECT COUNT(*) AS Value FROM sys.tables t
            JOIN sys.partitions p ON t.object_id = p.object_id AND p.index_id IN (0, 1)
            WHERE t.schema_id = SCHEMA_ID('dbo') AND t.name <> 'DanhMucSuKien' AND p.rows > 0
            """).SingleAsync() != 0)
            throw new InvalidOperationException("Bộ dữ liệu mẫu vtishan cần cơ sở dữ liệu QLSK mới hoặc chỉ có danh mục mặc định.");

        var password = config["QLSK:Demo:Password"]
            ?? throw new InvalidOperationException("Cần cấu hình QLSK:Demo:Password để tạo tài khoản mẫu.");
        await Accounts(db, password);
        await DatabaseSetup.Script(db, "Seed.010-policies-settings.sql");
        await DatabaseSetup.Script(db, "Seed.110-sample-catalog.sql");
        await DatabaseSetup.Script(db, "Seed.120-sample-activity.sql");
        await DemoSeed.ProtectRentals(db, services.GetRequiredService<IDataProtectionProvider>());
        var document = await DemoOrganizerDocuments.Create(services, db);
        try
        {
            await DatabaseSetup.Stamp(db, key, 1);
        }
        catch
        {
            File.Delete(document);
            throw;
        }
        await tx.CommitAsync();
        Console.WriteLine("Đã nạp bộ dữ liệu mẫu vtishan với 10 tài khoản cho mỗi vai trò.");
    }

    private static async Task Accounts(AppDbContext db, string password)
    {
        string[] givenNames = ["Minh An", "Thùy Dương", "Hoàng Nam", "Khánh Linh", "Đức Anh",
            "Thanh Hà", "Hải Yến", "Bảo Trâm", "Gia Huy", "Ngọc Mai"];
        string[] familyNames = ["Nguyễn", "Trần", "Lê", "Phạm", "Vũ"];
        var created = DateTime.UtcNow.AddMonths(-4);
        var accounts = new List<(VaiTroTaiKhoan Role, int Position, TaiKhoan Account)>();
        foreach (var role in Enum.GetValues<VaiTroTaiKhoan>())
        {
            var group = (int)role - 1;
            for (var i = 0; i < givenNames.Length; i++)
            {
                var username = $"vtishan{group * givenNames.Length + i + 1}";
                var account = AccountService.NewAccount($"{familyNames[group]} {givenNames[i]}", username,
                    $"{username}@gmail.com", null, password);
                account.VaiTro = role;
                account.NgayTao = created;
                account.EmailXacMinhLuc = created;
                if (role == VaiTroTaiKhoan.QuanLyHeThong) account.QuyenQuanLy = DemoSeed.ManagerPermissions;
                accounts.Add((role, i + 1, account));
            }
        }

        db.TaiKhoan.AddRange(accounts.Select(row => row.Account));
        await db.SaveChangesAsync();
        await db.Database.ExecuteSqlRawAsync("""
            CREATE TABLE #SampleAccount(Role int NOT NULL, Position int NOT NULL, Id int NOT NULL, PRIMARY KEY(Role, Position));
            CREATE TABLE #SeedAccount(Code varchar(30) PRIMARY KEY, Id int NOT NULL);
            """);
        foreach (var (role, position, account) in accounts)
            await db.Database.ExecuteSqlInterpolatedAsync($"INSERT #SampleAccount VALUES ({(int)role}, {position}, {account.Id})");
        await db.Database.ExecuteSqlRawAsync("INSERT #SeedAccount SELECT 'admin', Id FROM #SampleAccount WHERE Role=5 AND Position=1");
    }
}
