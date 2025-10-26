close all;
clc;

%% ============ 1. 直接读取车牌图像 ================
% 修改为你的真实车牌图片路径
YuanShi = imread('ChePaiKu\test.jpg');  % 举例：车牌图片 test.jpg

% 显示原始图像
figure('Name','车牌定位与识别流程','NumberTitle','off');
subplot(2,2,1), imshow(YuanShi), title('原始图像');

%% ============ 2. 图像预处理 ================
% 灰度化
YuanShiHuiDu = rgb2gray(YuanShi);           
subplot(2,2,2), imshow(YuanShiHuiDu), title('灰度图像');

% Canny算子边缘检测
BianYuan = edge(YuanShiHuiDu,'canny',0.5);   
subplot(2,2,3), imshow(BianYuan), title('Canny边缘检测');

% 腐蚀
se1 = [1;1;1]; 
FuShi = imerode(BianYuan,se1);               
subplot(2,2,4), imshow(FuShi), title('腐蚀结果');

% 闭运算填充
se2 = strel('rectangle',[25,25]);            
TianChong = imclose(FuShi,se2);             

% 形态学滤波，去除面积小于2000的小区域
YuanShiLvBo = bwareaopen(TianChong,2000);

% 如需查看结果，可取消注释
% figure; imshow(YuanShiLvBo); title('形态学滤波后图像');

%% ============ 3. 车牌定位（粗定位 + 精定位） ================
% --- 3.1 粗定位：行方向 ---
[y, x] = size(YuanShiLvBo);
YuCuDingWei = double(YuanShiLvBo);
Y1 = zeros(y,1);
for i = 1:y
    for j = 1:x
        if YuCuDingWei(i,j) == 1
            Y1(i,1) = Y1(i,1) + 1;
        end
    end
end
[~, MaxY] = max(Y1);

PY1 = MaxY;
while (PY1>1 && Y1(PY1,1) >= 50)
    PY1 = PY1 - 1;
end

PY2 = MaxY;
while (PY2<y && Y1(PY2,1) >= 50)
    PY2 = PY2 + 1;
end

% --- 3.2 粗定位：列方向 ---
X1 = zeros(1,x);
for j = 1:x
    for i = PY1:PY2
        if YuCuDingWei(i,j) == 1
            X1(1,j) = X1(1,j) + 1;
        end
    end
end

PX1 = 1;
while (PX1 < x && X1(1,PX1) < 3)
    PX1 = PX1 + 1;
end

PX3 = x;
while (PX3>PX1 && X1(1,PX3) < 3)
    PX3 = PX3 - 1;
end

CuDingWei = YuanShi(PY1:PY2, PX1:PX3, :);

figure('Name','车牌粗定位结果','NumberTitle','off');
imshow(CuDingWei), title('粗定位的车牌图像');

%% ============ 4. 车牌精定位 ================
% 4.1 二值化
CuDingWeiHuiDu = rgb2gray(CuDingWei);
c_max = double(max(CuDingWeiHuiDu(:)));
c_min = double(min(CuDingWeiHuiDu(:)));
T = round(c_max - (c_max - c_min)/3);
CuDingWeiErZhi = im2bw(CuDingWeiHuiDu, T/256);

% 4.2 去除边框干扰
YuJingDingWei = double(CuDingWeiErZhi);
[g,~] = size(YuJingDingWei);

% 去左边框
ZuoKuanDu = 0; 
KuanDuYuZhi = 5;
while sum(YuJingDingWei(:, ZuoKuanDu+1)) ~= 0
    ZuoKuanDu = ZuoKuanDu + 1;
    if (ZuoKuanDu+1) > size(YuJingDingWei,2)
        break;
    end
end
if ZuoKuanDu < KuanDuYuZhi
    YuJingDingWei(:, 1:ZuoKuanDu) = 0;
    YuJingDingWei = QieGe(YuJingDingWei);  % 你自定义的裁剪函数
end

% 去右边框
YouKuanDu = 0;
d = size(YuJingDingWei,2);
while d>1 && sum(YuJingDingWei(:, d-1)) ~= 0
    YouKuanDu = YouKuanDu + 1;
    d = d - 1;
end
if YouKuanDu < KuanDuYuZhi
    f = size(YuJingDingWei,2);
    YuJingDingWei(:, (f-YouKuanDu):f) = 0;
    YuJingDingWei = QieGe(YuJingDingWei);
end

figure('Name','车牌精定位结果','NumberTitle','off');
subplot(1,2,1), imshow(CuDingWeiErZhi), title('车牌二值图像(粗定位)');
subplot(1,2,2), imshow(YuJingDingWei), title('车牌二值图像(精定位)');

%% ============ 5. 字符分割 ================
ChePaiLvBo = bwareaopen(YuJingDingWei,20);  % 去除小白色噪声
[p,q] = size(ChePaiLvBo);
X3 = zeros(1,q);
for j = 1:q
    for i = 1:p
        if ChePaiLvBo(i,j) == 1
            X3(1,j) = X3(1,j) + 1;
        end
    end
end

figure('Name','车牌字符分割','NumberTitle','off');
imshow(ChePaiLvBo), title('定位后的车牌二值图像');

% 倒序分割字符
ChePaiYuFenGe = double(ChePaiLvBo);
Px0 = q; 
Px1 = q;

% 依次分割后 6 个字符
for i = 1:6
    while (Px0>0 && X3(1,Px0) < 3)
        Px0 = Px0 - 1;
    end
    Px1 = Px0;
    while ( (Px1>0 && X3(1,Px1) >= 3 ) || (Px0-Px1)<15 )
        Px1 = Px1 - 1;
        if Px1 <= 0
            break;
        end
    end
    ChePaiFenGe = ChePaiLvBo(:, Px1:Px0, :);
    imwrite(ChePaiFenGe, [int2str(8-i), '.jpg']); 
    Px0 = Px1;
end

% 第 1 个字符（最左字符）特殊处理
PX3 = Px1;
while (PX3>0 && X3(1,PX3) < 3)
    PX3 = PX3 - 1;
end
ZiFu1DingWei = ChePaiYuFenGe(:, 1:PX3, :);
imwrite(ZiFu1DingWei, '1.jpg');

%% ============ 6. 字符识别 ================
% ========== 6.1 读取字符图片，并进行大小/颜色处理 ==========
ZiFu1 = imresize(~imread('1.jpg'), [110 55],'bilinear');
ZiFu2 = imresize(~imread('2.jpg'), [110 55],'bilinear');
ZiFu3 = imresize(~imread('3.jpg'), [110 55],'bilinear');
ZiFu4 = imresize(~imread('4.jpg'), [110 55],'bilinear');
ZiFu5 = imresize(~imread('5.jpg'), [110 55],'bilinear');
ZiFu6 = imresize(~imread('6.jpg'), [110 55],'bilinear');
ZiFu7 = imresize(~imread('7.jpg'), [110 55],'bilinear');

% ========== 6.2 读取模板库（把MuBanKu改为moban），每张图片以其内容命名 ==========
% 假设你的识别逻辑需要“汉字+数字+字母” 3 类，可自行根据函数修改
HanZi = DuQuHanZi(imread('moban\川.bmp'), imread('moban\贵.bmp'), ...
                  imread('moban\京.bmp'), imread('moban\渝.bmp'), ...
                  imread('moban\粤.bmp'), imread('moban\鲁.bmp'), ...
                  imread('moban\浙.bmp'));

ShuZiZiMu = DuQuSZZM(imread('moban\0.bmp'), imread('moban\1.bmp'), ...
                     imread('moban\2.bmp'), imread('moban\3.bmp'), ...
                     imread('moban\4.bmp'), imread('moban\5.bmp'), ...
                     imread('moban\6.bmp'), imread('moban\7.bmp'), ...
                     imread('moban\8.bmp'), imread('moban\9.bmp'), ...
                     imread('moban\A.bmp'), imread('moban\B.bmp'), ...
                     imread('moban\C.bmp'), imread('moban\D.bmp'), ...
                     imread('moban\E.bmp'), imread('moban\F.bmp'), ...
                     imread('moban\G.bmp'), imread('moban\H.bmp'), ...
                     imread('moban\I.bmp'), imread('moban\J.bmp'), ...
                     imread('moban\K.bmp'), imread('moban\L.bmp'), ...
                     imread('moban\M.bmp'), imread('moban\N.bmp'), ...
                     imread('moban\O.bmp'), imread('moban\P.bmp'), ...
                     imread('moban\Q.bmp'), imread('moban\R.bmp'), ...
                     imread('moban\S.bmp'), imread('moban\T.bmp'), ...
                     imread('moban\U.bmp'), imread('moban\V.bmp'), ...
                     imread('moban\W.bmp'), imread('moban\X.bmp'), ...
                     imread('moban\Y.bmp'), imread('moban\Z.bmp'));

% 若你的汉字和数字字母分类逻辑不同，也可全部放在同一个函数中读取

%% ========== 6.3 开始逐一识别，注意将输出转换为字符 ==========
% 这里假设你的识别函数返回的就是对应字符的 ASCII 或者Unicode码，需要 char() 转换。
% 如果函数直接返回字符串，就不需要 char() 了。

ZiFu1JieGuo = char(ShiBieHanZi(HanZi, ZiFu1));     % 省份汉字
ZiFu2JieGuo = char(ShiBieSZZM(ShuZiZiMu, ZiFu2));  % 车牌第2位（可能是字母或数字）
ZiFu3JieGuo = char(ShiBieSZZM(ShuZiZiMu, ZiFu3));  % 车牌第3位
ZiFu4JieGuo = char(ShiBieSZZM(ShuZiZiMu, ZiFu4));  % 车牌第4位
ZiFu5JieGuo = char(ShiBieSZZM(ShuZiZiMu, ZiFu5));  % 车牌第5位
ZiFu6JieGuo = char(ShiBieSZZM(ShuZiZiMu, ZiFu6));  % 车牌第6位
ZiFu7JieGuo = char(ShiBieSZZM(ShuZiZiMu, ZiFu7));  % 车牌第7位

% 将 7 个字符拼成完整车牌号（字符串）
ShiBieJieGuo_str = [ZiFu1JieGuo, ZiFu2JieGuo, ZiFu3JieGuo, ...
                    ZiFu4JieGuo, ZiFu5JieGuo, ZiFu6JieGuo, ZiFu7JieGuo];

% 在命令行窗口中直接显示识别结果(而不是 ASCII 码)
disp(['识别结果: ', ShiBieJieGuo_str]);

%% ============ 7. 可选：保存到 Excel，避免存 ASCII 码 ============
fid = fopen('Data.xls','a+');
fprintf(fid,'%s\r\n', ShiBieJieGuo_str);
fclose(fid);
