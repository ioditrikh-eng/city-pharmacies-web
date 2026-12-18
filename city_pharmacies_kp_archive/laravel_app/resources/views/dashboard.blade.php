<!DOCTYPE html>
<html lang="uk">
<head>
    <meta charset="UTF-8">
    <title>Аптеки міста — ІС обліку медичних препаратів</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; background: #f5f7fa; color: #222; }
        h1, h2 { margin-top: 0; }
        .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(360px, 1fr)); gap: 16px; margin-bottom: 20px; }
        .card { background: #fff; border: 1px solid #dce1e7; border-radius: 8px; padding: 16px; }
        table { width: 100%; border-collapse: collapse; margin-top: 8px; font-size: 14px; }
        th, td { border: 1px solid #e2e6ec; padding: 8px; text-align: left; }
        th { background: #eef2f7; }
        input, select, button { padding: 6px 10px; margin: 4px 0; }
        .alert { background: #e6f7ed; border: 1px solid #52c41a; padding: 10px 14px; border-radius: 6px; margin-bottom: 16px; }
        .badge-group { background: #e6f0ff; color: #1d4ed8; padding: 2px 6px; border-radius: 4px; font-size: 12px; }
    </style>
</head>
<body>
    <h1>Аптеки міста — облік руху медичних препаратів і засобів</h1>

    @if(session('status'))
        <div class="alert">{{ session('status') }}</div>
    @endif

    <div class="card" style="margin-bottom: 20px;">
        <form method="GET" action="{{ route('dashboard') }}">
            <label>Аптека:</label>
            <select name="pharmacy_id">
                @foreach($pharmacies as $p)
                    <option value="{{ $p->pharmacy_id }}" @selected($pharmacyId == $p->pharmacy_id)>{{ $p->name }}</option>
                @endforeach
            </select>
            <label>Пошук препарату / коду:</label>
            <input type="text" name="q" value="{{ $search }}" placeholder="Наприклад: Ібупрофен або MED-001">
            <button type="submit">Застосувати</button>
        </form>
    </div>

    <div class="grid">
        <div class="card">
            <h2>Надходження товару (ціна постачання + націнка)</h2>
            <form method="POST" action="{{ route('supplies.store') }}">
                @csrf
                <select name="pharmacy_id" required>
                    @foreach($pharmacies as $p)<option value="{{ $p->pharmacy_id }}">{{ $p->name }}</option>@endforeach
                </select>
                <select name="supplier_id" required>
                    @foreach($suppliers as $s)<option value="{{ $s->supplier_id }}">{{ $s->name }}</option>@endforeach
                </select>
                <input type="text" name="doc_number" placeholder="№ накладної" required>
                <select name="item_id" required>
                    @foreach($hierarchyItems->where('is_group', 0) as $it)
                        <option value="{{ $it->item_id }}">{{ $it->sku }} — {{ $it->name }}</option>
                    @endforeach
                </select>
                <input type="number" name="qty" min="1" placeholder="Кількість" required>
                <input type="number" step="0.01" min="0.01" name="supply_price" placeholder="Ціна постачання" required>
                <button type="submit">Оприбуткувати</button>
            </form>
        </div>

        <div class="card">
            <h2>Витрата товару (формування чеку + знижка)</h2>
            <form method="POST" action="{{ route('receipts.store') }}">
                @csrf
                <select name="pharmacy_id" required>
                    @foreach($pharmacies as $p)<option value="{{ $p->pharmacy_id }}">{{ $p->name }}</option>@endforeach
                </select>
                <select name="customer_id">
                    <option value="">Роздрібний покупець (без картки)</option>
                    @foreach($customers as $c)
                        <option value="{{ $c->customer_id }}">{{ $c->full_name }} (знижка {{ $c->current_discount }}%, куплено {{ $c->total_spent }} грн)</option>
                    @endforeach
                </select>
                <select name="item_id" required>
                    @foreach($hierarchyItems->where('is_group', 0) as $it)
                        <option value="{{ $it->item_id }}">{{ $it->name }} ({{ $it->retail_price }} грн)</option>
                    @endforeach
                </select>
                <input type="number" name="qty" min="1" value="1" required>
                <button type="submit">Провести чек</button>
            </form>
        </div>

        <div class="card">
            <h2>Резервування та переміщення між аптеками</h2>
            <form method="POST" action="{{ route('reservations.store') }}">
                @csrf
                <strong>Резервування:</strong><br>
                <select name="pharmacy_id">@foreach($pharmacies as $p)<option value="{{ $p->pharmacy_id }}">{{ $p->name }}</option>@endforeach</select>
                <select name="item_id">@foreach($hierarchyItems->where('is_group', 0) as $it)<option value="{{ $it->item_id }}">{{ $it->name }}</option>@endforeach</select>
                <select name="customer_id">@foreach($customers as $c)<option value="{{ $c->customer_id }}">{{ $c->full_name }}</option>@endforeach</select>
                <input type="number" name="qty" min="1" value="1" required>
                <input type="number" name="hours_valid" min="1" max="168" value="24" required>
                <button type="submit">Зарезервувати</button>
            </form>
            <hr>
            <form method="POST" action="{{ route('transfers.store') }}">
                @csrf
                <strong>Переміщення між аптеками:</strong><br>
                <select name="from_pharmacy_id">@foreach($pharmacies as $p)<option value="{{ $p->pharmacy_id }}">З: {{ $p->name }}</option>@endforeach</select>
                <select name="to_pharmacy_id">@foreach($pharmacies as $p)<option value="{{ $p->pharmacy_id }}" @selected($loop->index == 1)>В: {{ $p->name }}</option>@endforeach</select>
                <select name="item_id">@foreach($hierarchyItems->where('is_group', 0) as $it)<option value="{{ $it->item_id }}">{{ $it->name }}</option>@endforeach</select>
                <input type="number" name="qty" min="1" value="5" required>
                <button type="submit">Перемістити</button>
            </form>
        </div>
    </div>

    <div class="card" style="margin-bottom: 20px;">
        <h2>Прайс-лист та залишки в обраній аптеці</h2>
        <table>
            <thead>
                <tr><th>Код</th><th>Назва</th><th>Категорія</th><th>Виробник</th><th>Од.</th><th>Ціна прайсу</th><th>Доступно</th><th>В резерві</th></tr>
            </thead>
            <tbody>
                @forelse($priceList as $row)
                    <tr>
                        <td>{{ $row->sku }}</td>
                        <td>{{ $row->item_name }}</td>
                        <td>{{ $row->category_name }}</td>
                        <td>{{ $row->manufacturer_name }}</td>
                        <td>{{ $row->unit }}</td>
                        <td>{{ number_format($row->price_list, 2) }} грн</td>
                        <td>{{ $row->qty_available }}</td>
                        <td>{{ $row->qty_reserved }}</td>
                    </tr>
                @empty
                    <tr><td colspan="8">Записів не знайдено.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>

    <div class="grid">
        <div class="card">
            <h2>Ієрархічний класифікатор препаратів і засобів</h2>
            <form method="POST" action="{{ route('items.store') }}" style="margin-bottom: 10px;">
                @csrf
                <select name="parent_id">
                    <option value="">— Кореневий елемент —</option>
                    @foreach($hierarchyItems->where('is_group', 1) as $grp)
                        <option value="{{ $grp->item_id }}">Група: {{ $grp->name }}</option>
                    @endforeach
                </select>
                <select name="is_group">
                    <option value="0">Товар/препарат</option>
                    <option value="1">Група класифікатора</option>
                </select>
                <input type="text" name="sku" placeholder="Код (напр. MED-010)" required>
                <input type="text" name="name" placeholder="Назва" required>
                <input type="text" name="unit" value="уп." required>
                <button type="submit">Додати</button>
            </form>
            <table>
                <thead><tr><th>ID</th><th>Батьківський ID</th><th>Тип</th><th>Код</th><th>Назва</th></tr></thead>
                <tbody>
                    @foreach($hierarchyItems as $it)
                        <tr>
                            <td>{{ $it->item_id }}</td>
                            <td>{{ $it->parent_id ?? '—' }}</td>
                            <td>@if($it->is_group)<span class="badge-group">Група</span>@else Препарат @endif</td>
                            <td>{{ $it->sku }}</td>
                            <td>{{ $it->name }}</td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>

        <div class="card">
            <h2>Повний акт інвентаризації</h2>
            <form method="POST" action="{{ route('inventory.create') }}" style="margin-bottom: 10px;">
                @csrf
                <select name="pharmacy_id">@foreach($pharmacies as $p)<option value="{{ $p->pharmacy_id }}">{{ $p->name }}</option>@endforeach</select>
                <input type="text" name="responsible_name" placeholder="Відповідальна особа" required>
                <button type="submit">Сформувати акт</button>
            </form>
            <table>
                <thead><tr><th>Акт</th><th>Аптека</th><th>Препарат</th><th>Облік</th><th>Факт</th><th>Різниця</th><th>Зміна факту</th></tr></thead>
                <tbody>
                    @foreach($inventoryRows as $inv)
                        <tr>
                            <td>#{{ $inv->inv_id }}</td>
                            <td>{{ $inv->pharmacy_name }}</td>
                            <td>{{ $inv->item_name }}</td>
                            <td>{{ $inv->book_qty }}</td>
                            <td>{{ $inv->fact_qty }}</td>
                            <td>{{ $inv->diff_qty }}</td>
                            <td>
                                <form method="POST" action="{{ route('inventory.fact', $inv->inv_item_id) }}" style="display:inline;">
                                    @csrf
                                    <input type="number" name="fact_qty" value="{{ $inv->fact_qty }}" min="0" style="width:65px;">
                                    <button type="submit">ОК</button>
                                </form>
                            </td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>
    </div>

    <div class="grid">
        <div class="card">
            <h2>Останні чеки та дисконтна програма</h2>
            <table>
                <thead><tr><th>№</th><th>Дата</th><th>Аптека</th><th>Покупець</th><th>Знижка</th><th>Сума</th></tr></thead>
                <tbody>
                    @foreach($receipts as $rc)
                        <tr>
                            <td>#{{ $rc->receipt_id }}</td>
                            <td>{{ $rc->receipt_date }}</td>
                            <td>{{ $rc->pharmacy_name }}</td>
                            <td>{{ $rc->customer_name ?? 'Роздріб' }}</td>
                            <td>{{ $rc->discount_applied }}%</td>
                            <td>{{ number_format($rc->total_amount, 2) }} грн</td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>

        <div class="card">
            <h2>Резервування товарів</h2>
            <table>
                <thead><tr><th>№</th><th>Аптека</th><th>Покупець</th><th>Препарат</th><th>К-сть</th><th>Статус</th></tr></thead>
                <tbody>
                    @foreach($reservations as $rs)
                        <tr>
                            <td>#{{ $rs->reservation_id }}</td>
                            <td>{{ $rs->pharmacy_name }}</td>
                            <td>{{ $rs->customer_name }}</td>
                            <td>{{ $rs->item_name }}</td>
                            <td>{{ $rs->qty }}</td>
                            <td>{{ $rs->status }}</td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>
    </div>
</body>
</html>
