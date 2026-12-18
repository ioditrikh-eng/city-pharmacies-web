<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\MedItem;

class MedItemController extends Controller
{
    public function store(Request $request)
    {
        $data = $request->validate([
            'parent_id' => 'nullable|integer|exists:med_items,item_id',
            'category_id' => 'nullable|integer|exists:categories,category_id',
            'manufacturer_id' => 'nullable|integer|exists:manufacturers,manufacturer_id',
            'sku' => 'required|string|max:40|unique:med_items,sku',
            'name' => 'required|string|max:200',
            'description' => 'nullable|string|max:500',
            'unit' => 'required|string|max:20',
            'is_group' => 'required|boolean',
            'base_price' => 'nullable|numeric|min:0',
            'retail_price' => 'nullable|numeric|min:0',
        ]);

        $data['base_price'] = $data['base_price'] ?? 0;
        $data['retail_price'] = $data['retail_price'] ?? 0;

        MedItem::create($data);

        return redirect()->route('dashboard')->with('status', 'Елемент додано до ієрархічного класифікатора.');
    }
}
