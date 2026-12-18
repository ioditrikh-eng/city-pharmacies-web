<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OperationController extends Controller
{
    public function storeSupply(Request $request)
    {
        $data = $request->validate([
            'pharmacy_id' => 'required|integer|exists:pharmacies,pharmacy_id',
            'supplier_id' => 'required|integer|exists:suppliers,supplier_id',
            'doc_number' => 'required|string|max:50',
            'item_id' => 'required|integer|exists:med_items,item_id',
            'qty' => 'required|integer|min:1',
            'supply_price' => 'required|numeric|min:0.01',
        ]);

        DB::transaction(function () use ($data) {
            $supplyId = DB::table('supplies')->insertGetId([
                'pharmacy_id' => $data['pharmacy_id'],
                'supplier_id' => $data['supplier_id'],
                'doc_number' => $data['doc_number'],
                'supply_date' => now(),
                'total_cost' => 0,
            ]);

            DB::table('supply_items')->insert([
                'supply_id' => $supplyId,
                'item_id' => $data['item_id'],
                'qty' => $data['qty'],
                'supply_price' => $data['supply_price'],
            ]);
        });

        return back()->with('status', 'Надходження проведено, залишок та прайс оновлено.');
    }

    public function storeReceipt(Request $request)
    {
        $data = $request->validate([
            'pharmacy_id' => 'required|integer|exists:pharmacies,pharmacy_id',
            'customer_id' => 'nullable|integer|exists:customers,customer_id',
            'item_id' => 'required|integer|exists:med_items,item_id',
            'qty' => 'required|integer|min:1',
        ]);

        DB::transaction(function () use ($data) {
            $discount = 0.00;
            if (!empty($data['customer_id'])) {
                $discount = (float) (DB::table('customers')
                    ->where('customer_id', $data['customer_id'])
                    ->value('current_discount') ?? 0.00);
            }

            $receiptId = DB::table('receipts')->insertGetId([
                'pharmacy_id' => $data['pharmacy_id'],
                'customer_id' => $data['customer_id'] ?? null,
                'receipt_date' => now(),
                'discount_applied' => $discount,
                'total_amount' => 0.00,
            ]);

            DB::table('receipt_items')->insert([
                'receipt_id' => $receiptId,
                'item_id' => $data['item_id'],
                'qty' => $data['qty'],
                'unit_price' => 0.00,
                'line_total' => 0.00,
            ]);
        });

        return back()->with('status', 'Чек сформовано, залишки та знижка клієнта перераховані.');
    }

    public function storeReservation(Request $request)
    {
        $data = $request->validate([
            'pharmacy_id' => 'required|integer|exists:pharmacies,pharmacy_id',
            'item_id' => 'required|integer|exists:med_items,item_id',
            'customer_id' => 'required|integer|exists:customers,customer_id',
            'qty' => 'required|integer|min:1',
            'hours_valid' => 'required|integer|min:1|max:168',
        ]);

        DB::statement('CALL sp_reserve_item(?, ?, ?, ?, ?)', [
            $data['pharmacy_id'], $data['item_id'], $data['customer_id'], $data['qty'], $data['hours_valid']
        ]);

        return back()->with('status', 'Товар зарезервовано.');
    }

    public function storeTransfer(Request $request)
    {
        $data = $request->validate([
            'from_pharmacy_id' => 'required|integer|different:to_pharmacy_id|exists:pharmacies,pharmacy_id',
            'to_pharmacy_id' => 'required|integer|exists:pharmacies,pharmacy_id',
            'item_id' => 'required|integer|exists:med_items,item_id',
            'qty' => 'required|integer|min:1',
        ]);

        DB::statement('CALL sp_transfer_item(?, ?, ?, ?)', [
            $data['from_pharmacy_id'], $data['to_pharmacy_id'], $data['item_id'], $data['qty']
        ]);

        return back()->with('status', 'Переміщення між аптеками виконано.');
    }

    public function createInventoryAct(Request $request)
    {
        $data = $request->validate([
            'pharmacy_id' => 'required|integer|exists:pharmacies,pharmacy_id',
            'responsible_name' => 'required|string|max:120',
        ]);

        DB::statement('CALL sp_create_inventory_act(?, ?)', [
            $data['pharmacy_id'], $data['responsible_name']
        ]);

        return back()->with('status', 'Акт інвентаризації сформовано.');
    }

    public function updateFactQty(Request $request, int $invItem)
    {
        $data = $request->validate([
            'fact_qty' => 'required|integer|min:0',
        ]);

        DB::table('inventory_items')
            ->where('inv_item_id', $invItem)
            ->update(['fact_qty' => $data['fact_qty']]);

        return back()->with('status', 'Фактичний залишок оновлено.');
    }
}
