// Deterministic frontend ASID lease allocator.
// ASID 0 is reserved; slots 1..SLOTS are recycled only with a matching
// generation token. This is a contract model, not an OS page-table walker.
module mmu_asid_allocator #(parameter SLOTS=4) (
 input wire clk,input wire rst_n,
 input wire alloc_req, output reg alloc_valid, output reg alloc_fail,
 output reg [7:0] alloc_asid, output reg [7:0] alloc_generation,
 input wire release_req,input wire [7:0] release_asid,input wire [7:0] release_generation,
 output reg release_valid, output reg release_reject);
 reg [SLOTS:0] used;
 reg [7:0] generation [0:SLOTS];
 integer i, ci;
 reg found;
 integer release_slot, alloc_slot;
 reg release_match;
 always @(*) begin
  release_slot=-1;
  release_match=1'b0;
  if(release_req) begin
   if(release_asid!=0 && release_asid<=SLOTS)
    release_slot=release_asid;
   if(release_slot>=1 && used[release_slot] && generation[release_slot]===release_generation)
    release_match=1'b1;
  end
  found=1'b0;
  alloc_slot=0;
  if(alloc_req) begin
   for(ci=1;ci<=SLOTS;ci=ci+1) begin
    if((!used[ci] || (release_match && release_slot==ci)) && !found) begin
     found=1'b1;
     alloc_slot=ci;
    end
   end
  end
 end
 always @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin
   used <= {(SLOTS+1){1'b0}}; used[0] <= 1'b1;
   alloc_valid<=0;alloc_fail<=0;alloc_asid<=0;alloc_generation<=0;release_valid<=0;release_reject<=0;
   for(i=0;i<=SLOTS;i=i+1) generation[i]<=0;
  end else begin
   alloc_valid<=0;alloc_fail<=0;release_valid<=0;release_reject<=0;
   if(release_req) begin
    if(release_match) begin
     used[release_slot]<=0; generation[release_slot]<=generation[release_slot]+1'b1; release_valid<=1;
    end else release_reject<=1;
   end
   if(alloc_req) begin
    if(found) begin
     used[alloc_slot]<=1; alloc_asid<=alloc_slot[7:0]; alloc_generation<=generation[alloc_slot]; alloc_valid<=1;
     if(release_match && release_slot==alloc_slot)
      alloc_generation<=generation[alloc_slot]+1'b1;
    end else alloc_fail<=1;
   end
  end
 end
endmodule
