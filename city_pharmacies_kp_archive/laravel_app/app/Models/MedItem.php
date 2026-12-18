<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MedItem extends Model
{
    protected $table = 'med_items';
    protected $primaryKey = 'item_id';
    public $timestamps = false;

    protected $fillable = [
        'parent_id', 'category_id', 'manufacturer_id', 'sku',
        'name', 'description', 'unit', 'is_group', 'base_price', 'retail_price'
    ];

    public function parent(): BelongsTo
    {
        return $this->belongsTo(MedItem::class, 'parent_id', 'item_id');
    }

    public function children(): HasMany
    {
        return $this->hasMany(MedItem::class, 'parent_id', 'item_id');
    }
}
