<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use App\Models\Pharmacy;
use App\Models\MedItem;
use App\Models\Customer;

class PharmacyDashboardController extends Controller
{
    public function index(Request $request)
    {
        $search = trim((string) $request->query('q', ''));
        $pharmacyId = (int) $request->query('pharmacy_id', 1);

        $pharmacies = Pharmacy::where('is_active', 1)->get();
        $customers = Customer::orderBy('full_name')->get();
        $suppliers = DB::table('suppliers')->orderBy('name')->get();
        $categories = DB::table('categories')->orderBy('name')->get();
        $manufacturers = DB::table('manufacturers')->orderBy('name')->get();

        $hierarchyItems = MedItem::with('parent')
            ->when($search !== '', function ($q) use ($search) {
                $q->where('name', 'like', "%{$search}%")
                  ->orWhere('sku', 'like', "%{$search}%");
            })
            ->orderBy('is_group', 'desc')
            ->orderBy('name')
            ->get();

        $priceList = DB::table('v_pharmacy_price_list')
            ->where('pharmacy_id', $pharmacyId)
            ->when($search !== '', function ($q) use ($search) {
                $q->where('item_name', 'like', "%{$search}%")
                  ->orWhere('sku', 'like', "%{$search}%");
            })
            ->get();

        $inventoryRows = DB::table('v_pharmacy_inventory_act')
            ->orderByDesc('inv_id')
            ->limit(30)
            ->get();

        $reservations = DB::table('reservations as r')
            ->join('pharmacies as p', 'p.pharmacy_id', '=', 'r.pharmacy_id')
            ->join('med_items as m', 'm.item_id', '=', 'r.item_id')
            ->join('customers as c', 'c.customer_id', '=', 'r.customer_id')
            ->select('r.*', 'p.name as pharmacy_name', 'm.name as item_name', 'c.full_name as customer_name')
            ->orderByDesc('r.reservation_id')
            ->limit(15)
            ->get();

        $receipts = DB::table('receipts as rc')
            ->join('pharmacies as p', 'p.pharmacy_id', '=', 'rc.pharmacy_id')
            ->leftJoin('customers as c', 'c.customer_id', '=', 'rc.customer_id')
            ->select('rc.*', 'p.name as pharmacy_name', 'c.full_name as customer_name')
            ->orderByDesc('rc.receipt_id')
            ->limit(15)
            ->get();

        return view('dashboard', compact(
            'search', 'pharmacyId', 'pharmacies', 'customers', 'suppliers',
            'categories', 'manufacturers', 'hierarchyItems', 'priceList',
            'inventoryRows', 'reservations', 'receipts'
        ));
    }
}
