Задача:

●	Детекция шара на разрешении 160x120 через перевод в HSV диапазон с ov2640 на tang nano 4k.

●	Отправка данных через UART (EMPU), который на скорости 115200/8N1 отправляет мок-пакет данных в формате: “0.00, 0.00, 0.00” (три действительных числа с фиксированной точкой, далее будут обозначать нормализованный центр шара-цели и его нормализованную площадь относительно кадра). Все числа в диапазоне [0.00, 1.00].

Описание модулей: 

src/video_top.v	video_top	Верхний уровень. Сброс, PLL, делитель XCLK, подключение камеры, весь тракт обработки и soc_top. Здесь же заданы HActive=160, VActive=120 и порог красного (H ≤ 10 или H ≥ 245, S ≥ 100, V ≥ 35). Содержит вспомогательные Reset_Sync (синхронный сброс) и key_flag (антидребезг кнопки).

src/soc_top.v	soc_top	Связка твёрдого ядра Gowin_EMPU_Top (Cortex-M3) с логикой: APB-мастер процессора → мост Gowin_APB2_Multiple; UART0 выведен на пин.

src/apb_blob_registers.v	Gowin_APB2_Multiple	Двухпортовая память результатов 64×32 бита. Пишется со стороны blob_detector в домене PIXCLK, читается процессором через APB (paddr[7:2]). Процессор только читает — конфликтов за память нет.

src/blob_detector.v	blob_detector	Ядро детектора. Читает серии пикселей из FIFO, помечает их метками, объединяет пересекающиеся серии (union-find), ведёт список объектов и для каждого считает массу, min/max по X и Y, суммы для центроида. В конце кадра пишет результаты в память. Конечный автомат на 20 состояний (START … WRITE_NUM_OBJ).

src/run_fifo.v	run_finder, run_fifo_manager, run_fifo	run_finder находит горизонтальные серии единичных пикселей (start/end по строке); run_fifo_manager упаковывает их в 17-битные слова и добавляет служебные маркеры «конец строки» / «конец кадра»; run_fifo — FIFO в режиме FWFT глубиной 8.

src/math_filter_morphology.v	low_complexity, ram_3bit	Морфологический фильтр 3×3 (эрозия/дилатация) с построчной памятью на 160 значений. Два экземпляра подряд (dilate → erode) дают операцию closing — убирает одиночные шумы, сохраняя размер пятна.

src/pixel_coord_gen.v	pixel_coord_gen	Счётчик координат пикселя X/Y по DE/HS/VS; формирует импульсы color_end_line и color_end_frame по спадам синхросигналов.

src/rgb_to_hsv.v	rgb_to_hsv, pipeline, hsv_div	RGB565 → HSV (H и S — 8 бит, V — 6 бит). Два делителя hsv_div (16-ступенчатый конвейер), компенсация задержки 19 тактов для DE и синхросигналов.

src/threshold_and_detect.v	red_filter	Параметризуемый порог «красный/не красный» в HSV. В текущей сборке не инстанцируется — та же логика записана инлайн в video_top.v. Оставлен как отдельный готовый модуль.

src/camera/sccb_Controller.v	sccb_Controller	Автомат инициализации сенсора: выдержка сброса (≈8 мс), затем запуск записи регистров, сигнал done по завершении.

src/camera/sccb_Interface.v	sccb_Interface	Программный мастер SCCB (I²C-подобный) на линиях SIOC/SIOD, побайтовая запись «адрес регистра + значение».

src/camera/sccb_Registers.v	sccb_Registers	ROM на 177 записей: таблица регистров сенсора (сброс, BANK_SEL, формат, окно 160×120, экспозиция, AWB).

src/camera/cmos_8_16bit.v	cmos_8_16bit	Склеивает два 8-битных слова сенсора в одно 16-битное (RGB565), формируя корректный de.

src/gowin_pllvr/gowin_pllvr.v	Gowin_PLLVR	PLL: 27 МГц → 60 МГц (sys_clk). Отдельный CLKDIV делит на 5 → 12 МГц на XCLK сенсора.

src/gowin_sdp/run_ram/run_ram.v	run_ram	Двухпортовая RAM (IP Gowin): таблица серий текущей/предыдущей строки для blob_detector.

src/gowin_sdp/feature_ram/feature_ram.v	feature_ram	Двухпортовая RAM (IP Gowin): признаки объектов (масса, границы, суммы координат) в blob_detector.

src/gowin_empu/gowin_empu.v	Gowin_EMPU_Top	IP твёрдого Cortex-M3 в GW1NSR-4C: UART0, SPI, APB-мастер, GPIO.
mcu/blob_uart_demo.c	—	Прошивка для M3: читает регистры результатов и печатает строку в UART (9600 8-N-1).

видео:

[Tang Nano 4K Cortex M3 APB Access to FPGA-Based Designs](https://www.youtube.com/watch?v=6wGrsRgHWBU)

[Tang Nano 4K: Getting Started with Its Cortex M3 Core](https://www.youtube.com/watch?v=pC7OXV67fqM)

полезные ссылки:

[grughuhler/tang_4k_apb](https://github.com/grughuhler/tang_4k_apb) 

[Alchitry — Hexapod](https://alchitry.com/tutorials/projects/hexapod/)

[Gowin FPGA Tutorials — Gowin EMPU](https://github.com/dhia-zerrari/gowin_fpga_tutorials/blob/main/gowin_empu/README.md)
