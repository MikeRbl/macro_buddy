import mongoose from "mongoose";
import { NextRequest, NextResponse } from "next/server";
import { requireProfessional } from "@/lib/coach";
import Credential from "@/models/Credential";

/** DELETE /api/pro/credentials/:id → quita uno de mis documentos. */
export async function DELETE(req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  const pro = await requireProfessional(req);
  if (pro instanceof NextResponse) return pro;
  const { id } = await params;
  const gone = mongoose.isValidObjectId(id)
    ? await Credential.deleteOne({ _id: id, user_id: pro._id }).exec()
    : { deletedCount: 0 };
  if (!gone.deletedCount) return NextResponse.json({ error: "No encontramos ese documento." }, { status: 404 });
  return NextResponse.json({ success: true });
}
