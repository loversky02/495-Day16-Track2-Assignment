# Báo cáo ngắn: CPU Benchmark

Kết quả gần nhất trên `n2-standard-8` cho thấy thời gian training LightGBM khoảng `1.03s`, phù hợp cho bài toán tabular cỡ vừa như `creditcard.csv`.
AUC-ROC đạt `0.8279`, cho thấy mô hình vẫn giữ chất lượng phân biệt tốt dù chạy hoàn toàn trên CPU.
Tốc độ inference trên CPU rất nhanh: độ trễ 1 mẫu khoảng `0.90ms`, throughput khoảng `0.002263ms/row` với batch 1000 mẫu.
So với lần đo trước (`training ~1.02s`, `AUC ~0.8213`, `throughput ~0.002229ms/row`), kết quả hiện tại tương đương về tốc độ và cải thiện nhẹ về AUC.
Việc dùng CPU là bắt buộc trong bối cảnh hiện tại do tài khoản mới/Free Tier chưa có GPU quota hoặc đang bị khóa quyền cấp GPU.
Vì vậy, CPU là lựa chọn khả dụng nhất để hoàn thành benchmark ổn định, tái lập được và không gián đoạn tiến độ.
Ngoài ra, chi phí CPU `n2-standard-8` (xấp xỉ `$0.43/giờ`) cũng thấp hơn GPU T4 (xấp xỉ `$0.54/giờ`) cho nhu cầu benchmark cơ bản.
